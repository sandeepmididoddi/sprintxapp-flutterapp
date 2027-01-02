"""Business logic for Phase 3 Core Social Platform."""

import base64
import re
import uuid
from datetime import datetime

from fastapi import HTTPException, status
from sqlalchemy import and_, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.logging import request_id_ctx
from app.models.identity import AuditLog, User, UserProfile
from app.models.social import (
    Comment,
    Connection,
    ConnectionStatus,
    Follow,
    MediaAsset,
    MediaStatus,
    Post,
    Reaction,
    ReactionKind,
    Sprint,
    Startup,
    StartupMember,
)
from app.schemas.social import (
    CommentCreateRequest,
    CommentResponse,
    ConnectionResponse,
    DirectoryPageResponse,
    ExploreResponse,
    FeedPageResponse,
    FollowResponse,
    MediaUploadRequest,
    MediaUploadResponse,
    PostCreateRequest,
    PostResponse,
    PublicProfileResponse,
    ReactionToggleResponse,
    SearchResponse,
    SprintCreateRequest,
    SprintResponse,
    SprintUpdateRequest,
    StartupCreateRequest,
    StartupResponse,
)

ALLOWED_MEDIA_MIME_TYPES = {
    "image/jpeg",
    "image/png",
    "image/webp",
    "application/pdf",
}


def _encode_post_cursor(created_at: datetime, post_id: uuid.UUID) -> str:
    raw = f"{created_at.isoformat()}|{post_id}"
    return base64.urlsafe_b64encode(raw.encode("utf-8")).decode("ascii").rstrip("=")


def _decode_post_cursor(cursor: str) -> tuple[datetime, uuid.UUID]:
    try:
        padded = cursor + "=" * (-len(cursor) % 4)
        decoded = base64.urlsafe_b64decode(padded.encode("ascii")).decode("utf-8")
        ts_str, id_str = decoded.split("|", 1)
        return datetime.fromisoformat(ts_str), uuid.UUID(id_str)
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid feed cursor",
        ) from exc


class SocialService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    def _audit(
        self,
        actor_id: uuid.UUID,
        action: str,
        target_type: str,
        target_id: str,
        metadata: dict[str, object] | None = None,
    ) -> None:
        self._session.add(
            AuditLog(
                actor_user_id=actor_id,
                action=action,
                target_type=target_type,
                target_id=target_id,
                metadata_json=metadata or {},
                request_id=request_id_ctx.get(),
            )
        )

    async def get_public_profile(
        self, target_user_id: uuid.UUID, viewer_id: uuid.UUID
    ) -> PublicProfileResponse:
        user = await self._session.get(User, target_user_id)
        if user is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
        profile = await self._session.get(UserProfile, target_user_id)

        followers_count = (
            await self._session.execute(
                select(func.count(Follow.id)).where(Follow.target_user_id == target_user_id)
            )
        ).scalar_one()
        connections_count = (
            await self._session.execute(
                select(func.count(Connection.id)).where(
                    Connection.status == ConnectionStatus.ACCEPTED,
                    or_(
                        Connection.requester_user_id == target_user_id,
                        Connection.addressee_user_id == target_user_id,
                    ),
                )
            )
        ).scalar_one()
        articles_count = (
            await self._session.execute(
                select(func.count(Post.id)).where(Post.author_user_id == target_user_id)
            )
        ).scalar_one()
        is_following = (
            await self._session.execute(
                select(Follow.id).where(
                    Follow.follower_user_id == viewer_id,
                    Follow.target_user_id == target_user_id,
                )
            )
        ).scalar_one_or_none() is not None

        return PublicProfileResponse(
            user_id=target_user_id,
            display_name=profile.display_name if profile else None,
            username=profile.username if profile else None,
            headline=profile.headline if profile else None,
            bio=profile.bio if profile else None,
            location=profile.location if profile else None,
            primary_persona=profile.primary_persona if profile else None,
            interests=list(profile.interests) if profile and profile.interests else [],
            followers_count=followers_count,
            connections_count=connections_count,
            articles_count=articles_count,
            is_following=is_following,
        )

    async def _connection_peer_ids(self, viewer_id: uuid.UUID) -> set[uuid.UUID]:
        accepted = (
            await self._session.execute(
                select(Connection).where(
                    Connection.status == ConnectionStatus.ACCEPTED,
                    or_(
                        Connection.requester_user_id == viewer_id,
                        Connection.addressee_user_id == viewer_id,
                    ),
                )
            )
        ).scalars()
        peer_ids: set[uuid.UUID] = set()
        for conn in accepted:
            peer_ids.add(
                conn.addressee_user_id
                if conn.requester_user_id == viewer_id
                else conn.requester_user_id
            )
        return peer_ids

    async def _serialize_posts_batch(
        self, posts: list[Post], viewer_id: uuid.UUID
    ) -> list[PostResponse]:
        if not posts:
            return []
        post_ids = [p.id for p in posts]
        author_ids = list({p.author_user_id for p in posts})

        profiles_map: dict[uuid.UUID, UserProfile] = {
            prof.user_id: prof
            for prof in (
                await self._session.execute(
                    select(UserProfile).where(UserProfile.user_id.in_(author_ids))
                )
            )
            .scalars()
            .all()
        }

        reaction_rows = (
            await self._session.execute(
                select(Reaction.post_id, Reaction.kind, func.count(Reaction.id))
                .where(Reaction.post_id.in_(post_ids))
                .group_by(Reaction.post_id, Reaction.kind)
            )
        ).all()
        counts_map: dict[tuple[uuid.UUID, ReactionKind], int] = {
            (pid, kind): int(cnt) for pid, kind, cnt in reaction_rows
        }

        comment_rows = (
            await self._session.execute(
                select(Comment.post_id, func.count(Comment.id))
                .where(Comment.post_id.in_(post_ids))
                .group_by(Comment.post_id)
            )
        ).all()
        comments_map: dict[uuid.UUID, int] = {pid: int(cnt) for pid, cnt in comment_rows}

        viewer_rows = (
            await self._session.execute(
                select(Reaction.post_id, Reaction.kind).where(
                    Reaction.post_id.in_(post_ids), Reaction.user_id == viewer_id
                )
            )
        ).all()
        viewer_kinds_by_post: dict[uuid.UUID, set[ReactionKind]] = {}
        for pid, kind in viewer_rows:
            viewer_kinds_by_post.setdefault(pid, set()).add(kind)

        peers = await self._connection_peer_ids(viewer_id)

        out: list[PostResponse] = []
        for post in posts:
            profile = profiles_map.get(post.author_user_id)
            viewer_kinds = viewer_kinds_by_post.get(post.id, set())
            out.append(
                PostResponse(
                    id=post.id,
                    author_user_id=post.author_user_id,
                    author_display_name=profile.display_name if profile else None,
                    author_headline=profile.headline if profile else None,
                    startup_id=post.startup_id,
                    title=post.title,
                    body=post.body,
                    category=post.category,
                    location=post.location,
                    likes_count=counts_map.get((post.id, ReactionKind.LIKE), 0),
                    bookmarks_count=counts_map.get((post.id, ReactionKind.BOOKMARK), 0),
                    comments_count=comments_map.get(post.id, 0),
                    reposts_count=counts_map.get((post.id, ReactionKind.REPOST), 0),
                    liked_by_me=ReactionKind.LIKE in viewer_kinds,
                    bookmarked_by_me=ReactionKind.BOOKMARK in viewer_kinds,
                    reposted_by_me=ReactionKind.REPOST in viewer_kinds,
                    from_connection=(
                        post.author_user_id in peers or post.author_user_id == viewer_id
                    ),
                    created_at=post.created_at,
                    updated_at=post.updated_at,
                )
            )
        return out

    async def _serialize_post(self, post: Post, viewer_id: uuid.UUID) -> PostResponse:
        return (await self._serialize_posts_batch([post], viewer_id))[0]

    async def create_post(self, author: User, payload: PostCreateRequest) -> PostResponse:
        post = Post(
            author_user_id=author.id,
            startup_id=payload.startup_id,
            title=payload.title,
            body=payload.body,
            category=payload.category,
            location=payload.location,
        )
        self._session.add(post)
        await self._session.flush()
        self._audit(author.id, "post.created", "post", str(post.id))
        await self._session.commit()
        return await self._serialize_post(post, author.id)

    async def _build_posts_query(
        self,
        viewer_id: uuid.UUID,
        *,
        category: str | None = None,
        tab: str = "trending",
        q: str | None = None,
    ):
        stmt = select(Post)
        if category and category != "All":
            stmt = stmt.where(Post.category == category)
        if q:
            like_pattern = f"%{q}%"
            stmt = stmt.where(or_(Post.title.ilike(like_pattern), Post.body.ilike(like_pattern)))
        if tab == "connections":
            peer_ids = await self._connection_peer_ids(viewer_id)
            peer_ids.add(viewer_id)
            stmt = stmt.where(Post.author_user_id.in_(peer_ids))
        return stmt

    async def list_posts(
        self,
        viewer_id: uuid.UUID,
        *,
        category: str | None = None,
        tab: str = "trending",
        q: str | None = None,
        limit: int = 20,
        offset: int = 0,
    ) -> list[PostResponse]:
        stmt = await self._build_posts_query(viewer_id, category=category, tab=tab, q=q)
        stmt = (
            stmt.order_by(Post.created_at.desc(), Post.id.desc())
            .limit(min(limit, 50))
            .offset(max(offset, 0))
        )
        posts = list((await self._session.execute(stmt)).scalars().all())
        return await self._serialize_posts_batch(posts, viewer_id)

    async def list_posts_feed(
        self,
        viewer_id: uuid.UUID,
        *,
        category: str | None = None,
        tab: str = "trending",
        q: str | None = None,
        limit: int = 15,
        cursor: str | None = None,
    ) -> FeedPageResponse:
        page_size = max(1, min(limit, 50))
        stmt = await self._build_posts_query(viewer_id, category=category, tab=tab, q=q)
        if cursor:
            c_dt, c_id = _decode_post_cursor(cursor)
            stmt = stmt.where(
                or_(
                    Post.created_at < c_dt,
                    and_(Post.created_at == c_dt, Post.id < c_id),
                )
            )
        stmt = stmt.order_by(Post.created_at.desc(), Post.id.desc()).limit(page_size + 1)
        rows = list((await self._session.execute(stmt)).scalars().all())
        has_more = len(rows) > page_size
        page_rows = rows[:page_size]
        items = await self._serialize_posts_batch(page_rows, viewer_id)
        next_cursor = (
            _encode_post_cursor(page_rows[-1].created_at, page_rows[-1].id)
            if has_more and page_rows
            else None
        )
        return FeedPageResponse(items=items, next_cursor=next_cursor, has_more=has_more)

    async def list_connections_directory(
        self,
        viewer_id: uuid.UUID,
        *,
        tier: str = "suggested",
        limit: int = 15,
        cursor: str | None = None,
    ) -> DirectoryPageResponse:
        page_size = max(1, min(limit, 50))
        offset = 0
        if cursor:
            try:
                offset = max(0, int(cursor))
            except ValueError as exc:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid directory cursor"
                ) from exc

        peer_ids = await self._connection_peer_ids(viewer_id)
        stmt = select(UserProfile).where(UserProfile.user_id != viewer_id)
        if tier == "connected":
            if not peer_ids:
                return DirectoryPageResponse(tier=tier, items=[], next_cursor=None, has_more=False)
            stmt = stmt.where(UserProfile.user_id.in_(peer_ids))
        elif peer_ids:
            stmt = stmt.where(UserProfile.user_id.notin_(peer_ids))

        if tier == "recommended":
            stmt = stmt.where(
                or_(
                    UserProfile.primary_persona.ilike("%investor%"),
                    UserProfile.primary_persona.ilike("%mentor%"),
                    UserProfile.primary_persona.ilike("%founder%"),
                )
            )

        stmt = stmt.order_by(UserProfile.user_id.asc()).offset(offset).limit(page_size + 1)
        rows = list((await self._session.execute(stmt)).scalars().all())
        has_more = len(rows) > page_size
        page_rows = rows[:page_size]
        items = [await self.get_public_profile(p.user_id, viewer_id) for p in page_rows]
        next_cursor = str(offset + page_size) if has_more else None
        return DirectoryPageResponse(
            tier=tier, items=items, next_cursor=next_cursor, has_more=has_more
        )

    async def get_post(self, post_id: uuid.UUID, viewer_id: uuid.UUID) -> PostResponse:
        post = await self._session.get(Post, post_id)
        if post is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")
        return await self._serialize_post(post, viewer_id)

    async def delete_post(self, post_id: uuid.UUID, actor: User) -> None:
        post = await self._session.get(Post, post_id)
        if post is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")
        if post.author_user_id != actor.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the author can delete this post",
            )
        await self._session.delete(post)
        self._audit(actor.id, "post.deleted", "post", str(post_id))
        await self._session.commit()

    async def toggle_reaction(
        self, post_id: uuid.UUID, user: User, kind: ReactionKind
    ) -> ReactionToggleResponse:
        post = await self._session.get(Post, post_id)
        if post is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")
        existing = (
            await self._session.execute(
                select(Reaction).where(
                    Reaction.post_id == post_id,
                    Reaction.user_id == user.id,
                    Reaction.kind == kind,
                )
            )
        ).scalar_one_or_none()
        if existing is not None:
            await self._session.delete(existing)
            active = False
        else:
            self._session.add(Reaction(post_id=post_id, user_id=user.id, kind=kind))
            active = True
        await self._session.commit()
        count = (
            await self._session.execute(
                select(func.count(Reaction.id)).where(
                    Reaction.post_id == post_id, Reaction.kind == kind
                )
            )
        ).scalar_one()
        return ReactionToggleResponse(post_id=post_id, kind=kind, active=active, count=count)

    async def add_comment(
        self, post_id: uuid.UUID, author: User, payload: CommentCreateRequest
    ) -> CommentResponse:
        if await self._session.get(Post, post_id) is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")
        comment = Comment(post_id=post_id, author_user_id=author.id, body=payload.body)
        self._session.add(comment)
        await self._session.commit()
        profile = await self._session.get(UserProfile, author.id)
        return CommentResponse(
            id=comment.id,
            post_id=comment.post_id,
            author_user_id=comment.author_user_id,
            author_display_name=profile.display_name if profile else None,
            body=comment.body,
            created_at=comment.created_at,
        )

    async def list_comments(self, post_id: uuid.UUID) -> list[CommentResponse]:
        if await self._session.get(Post, post_id) is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")
        comments = list(
            (
                await self._session.execute(
                    select(Comment)
                    .where(Comment.post_id == post_id)
                    .order_by(Comment.created_at.asc())
                )
            )
            .scalars()
            .all()
        )
        out: list[CommentResponse] = []
        for c in comments:
            prof = await self._session.get(UserProfile, c.author_user_id)
            out.append(
                CommentResponse(
                    id=c.id,
                    post_id=c.post_id,
                    author_user_id=c.author_user_id,
                    author_display_name=prof.display_name if prof else None,
                    body=c.body,
                    created_at=c.created_at,
                )
            )
        return out

    async def follow_user(self, actor: User, target_user_id: uuid.UUID) -> FollowResponse:
        if actor.id == target_user_id:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail="Cannot follow yourself",
            )
        if await self._session.get(User, target_user_id) is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
        existing = (
            await self._session.execute(
                select(Follow).where(
                    Follow.follower_user_id == actor.id,
                    Follow.target_user_id == target_user_id,
                )
            )
        ).scalar_one_or_none()
        if existing is None:
            self._session.add(Follow(follower_user_id=actor.id, target_user_id=target_user_id))
            await self._session.commit()
        count = (
            await self._session.execute(
                select(func.count(Follow.id)).where(Follow.target_user_id == target_user_id)
            )
        ).scalar_one()
        return FollowResponse(
            target_user_id=target_user_id, following=True, followers_count=count
        )

    async def unfollow_user(self, actor: User, target_user_id: uuid.UUID) -> FollowResponse:
        existing = (
            await self._session.execute(
                select(Follow).where(
                    Follow.follower_user_id == actor.id,
                    Follow.target_user_id == target_user_id,
                )
            )
        ).scalar_one_or_none()
        if existing is not None:
            await self._session.delete(existing)
            await self._session.commit()
        count = (
            await self._session.execute(
                select(func.count(Follow.id)).where(Follow.target_user_id == target_user_id)
            )
        ).scalar_one()
        return FollowResponse(
            target_user_id=target_user_id, following=False, followers_count=count
        )

    async def request_connection(
        self, actor: User, target_user_id: uuid.UUID
    ) -> ConnectionResponse:
        if actor.id == target_user_id:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail="Cannot connect with yourself",
            )
        if await self._session.get(User, target_user_id) is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
        existing = (
            await self._session.execute(
                select(Connection).where(
                    or_(
                        (Connection.requester_user_id == actor.id)
                        & (Connection.addressee_user_id == target_user_id),
                        (Connection.requester_user_id == target_user_id)
                        & (Connection.addressee_user_id == actor.id),
                    )
                )
            )
        ).scalar_one_or_none()
        if existing is not None:
            return ConnectionResponse.model_validate(existing)
        conn = Connection(
            requester_user_id=actor.id,
            addressee_user_id=target_user_id,
            status=ConnectionStatus.PENDING,
        )
        self._session.add(conn)
        await self._session.commit()
        return ConnectionResponse.model_validate(conn)

    async def respond_connection(
        self, actor: User, connection_id: uuid.UUID, new_status: ConnectionStatus
    ) -> ConnectionResponse:
        if new_status == ConnectionStatus.PENDING:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail="Response status must be ACCEPTED or DECLINED",
            )
        conn = await self._session.get(Connection, connection_id)
        if conn is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND, detail="Connection request not found"
            )
        if conn.addressee_user_id != actor.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the recipient can respond to this connection request",
            )
        conn.status = new_status
        await self._session.commit()
        return ConnectionResponse.model_validate(conn)

    async def remove_connection(self, actor: User, target_user_id: uuid.UUID) -> None:
        conn = (
            await self._session.execute(
                select(Connection).where(
                    or_(
                        and_(
                            Connection.requester_user_id == actor.id,
                            Connection.addressee_user_id == target_user_id,
                        ),
                        and_(
                            Connection.requester_user_id == target_user_id,
                            Connection.addressee_user_id == actor.id,
                        ),
                    )
                )
            )
        ).scalar_one_or_none()
        if conn is not None:
            await self._session.delete(conn)
            self._audit(actor.id, "connection.removed", "connection", str(conn.id))
            await self._session.commit()

    async def create_startup(self, owner: User, payload: StartupCreateRequest) -> StartupResponse:
        exists = (
            await self._session.execute(select(Startup.id).where(Startup.slug == payload.slug))
        ).scalar_one_or_none()
        if exists is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT, detail="Startup slug is already taken"
            )
        startup = Startup(owner_user_id=owner.id, **payload.model_dump())
        self._session.add(startup)
        await self._session.flush()
        self._session.add(StartupMember(startup_id=startup.id, user_id=owner.id, role="founder"))
        self._audit(owner.id, "startup.created", "startup", str(startup.id))
        await self._session.commit()
        return StartupResponse.model_validate(startup)

    async def list_startups(self, limit: int = 20) -> list[StartupResponse]:
        rows = (
            await self._session.execute(
                select(Startup).order_by(Startup.created_at.desc()).limit(min(limit, 50))
            )
        ).scalars()
        return [StartupResponse.model_validate(s) for s in rows]

    async def create_sprint(self, owner: User, payload: SprintCreateRequest) -> SprintResponse:
        sprint = Sprint(owner_user_id=owner.id, **payload.model_dump())
        self._session.add(sprint)
        await self._session.flush()
        self._audit(owner.id, "sprint.created", "sprint", str(sprint.id))
        await self._session.commit()
        return SprintResponse.model_validate(sprint)

    async def list_sprints(self, owner_user_id: uuid.UUID) -> list[SprintResponse]:
        rows = (
            await self._session.execute(
                select(Sprint)
                .where(Sprint.owner_user_id == owner_user_id)
                .order_by(Sprint.created_at.desc())
            )
        ).scalars()
        return [SprintResponse.model_validate(s) for s in rows]

    async def update_sprint(
        self, sprint_id: uuid.UUID, actor: User, payload: SprintUpdateRequest
    ) -> SprintResponse:
        sprint = await self._session.get(Sprint, sprint_id)
        if sprint is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Sprint not found")
        if sprint.owner_user_id != actor.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the sprint owner can update it",
            )
        for key, value in payload.model_dump(exclude_unset=True).items():
            setattr(sprint, key, value)
        self._audit(actor.id, "sprint.updated", "sprint", str(sprint.id))
        await self._session.commit()
        return SprintResponse.model_validate(sprint)

    async def request_media_upload(
        self, owner: User, payload: MediaUploadRequest
    ) -> MediaUploadResponse:
        if payload.mime_type not in ALLOWED_MEDIA_MIME_TYPES:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail=f"Unsupported MIME type. Allowed: {sorted(ALLOWED_MEDIA_MIME_TYPES)}",
            )
        safe_purpose = re.sub(r"[^a-z0-9_-]+", "-", payload.purpose.lower()).strip("-") or "media"
        asset_id = uuid.uuid4()
        object_key = f"uploads/{safe_purpose}/{owner.id}/{asset_id}"
        asset = MediaAsset(
            id=asset_id,
            owner_user_id=owner.id,
            purpose=safe_purpose,
            mime_type=payload.mime_type,
            size_bytes=payload.size_bytes,
            object_key=object_key,
            status=MediaStatus.PENDING_UPLOAD,
        )
        self._session.add(asset)
        await self._session.commit()
        # Real presigned PUT URL will be generated once S3_MEDIA_BUCKET is provisioned in AWS.
        return MediaUploadResponse(
            id=asset.id,
            object_key=asset.object_key,
            status=asset.status,
            upload_url=None,
            upload_url_status="s3_not_configured",
        )

    async def explore(self, viewer: User) -> ExploreResponse:
        profiles = list(
            (
                await self._session.execute(
                    select(UserProfile).where(UserProfile.user_id != viewer.id).limit(20)
                )
            )
            .scalars()
            .all()
        )
        recommended = [await self.get_public_profile(p.user_id, viewer.id) for p in profiles]
        accepted = list(
            (
                await self._session.execute(
                    select(Connection).where(
                        Connection.status == ConnectionStatus.ACCEPTED,
                        or_(
                            Connection.requester_user_id == viewer.id,
                            Connection.addressee_user_id == viewer.id,
                        ),
                    )
                )
            )
            .scalars()
            .all()
        )
        connections = [
            await self.get_public_profile(
                c.addressee_user_id if c.requester_user_id == viewer.id else c.requester_user_id,
                viewer.id,
            )
            for c in accepted
        ]
        startups = await self.list_startups(limit=10)
        return ExploreResponse(
            recommended_users=recommended,
            connections=connections,
            startups=startups,
        )

    async def search(self, viewer: User, q: str) -> SearchResponse:
        pattern = f"%{q}%"
        matched_profiles = list(
            (
                await self._session.execute(
                    select(UserProfile)
                    .where(
                        or_(
                            UserProfile.display_name.ilike(pattern),
                            UserProfile.username.ilike(pattern),
                            UserProfile.headline.ilike(pattern),
                        )
                    )
                    .limit(10)
                )
            )
            .scalars()
            .all()
        )
        users = [await self.get_public_profile(p.user_id, viewer.id) for p in matched_profiles]
        startups = [
            StartupResponse.model_validate(s)
            for s in (
                await self._session.execute(
                    select(Startup)
                    .where(or_(Startup.name.ilike(pattern), Startup.tagline.ilike(pattern)))
                    .limit(10)
                )
            )
            .scalars()
            .all()
        ]
        posts = await self.list_posts(viewer.id, q=q, limit=10)
        return SearchResponse(query=q, users=users, startups=startups, posts=posts)
