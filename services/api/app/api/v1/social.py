"""Phase 3 REST API routes for social feed, profiles, startups, sprints, search, and media."""

import uuid

from fastapi import APIRouter, Query, Response, status

from app.auth.dependencies import CurrentUserDep, DbSessionDep
from app.schemas.social import (
    CommentCreateRequest,
    CommentResponse,
    ConnectionRequestCreate,
    ConnectionRespondRequest,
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
    ReactionToggleRequest,
    ReactionToggleResponse,
    SearchResponse,
    SprintCreateRequest,
    SprintResponse,
    SprintUpdateRequest,
    StartupCreateRequest,
    StartupResponse,
)
from app.services.live_hub import live_hub
from app.services.social import SocialService

router = APIRouter(tags=["social"])


@router.get("/users/{user_id}", response_model=PublicProfileResponse)
async def get_public_profile(
    user_id: uuid.UUID, viewer: CurrentUserDep, session: DbSessionDep
) -> PublicProfileResponse:
    return await SocialService(session).get_public_profile(user_id, viewer.id)


@router.post("/users/{user_id}/follow", response_model=FollowResponse)
async def follow_user(
    user_id: uuid.UUID, actor: CurrentUserDep, session: DbSessionDep
) -> FollowResponse:
    return await SocialService(session).follow_user(actor, user_id)


@router.delete("/users/{user_id}/follow", response_model=FollowResponse)
async def unfollow_user(
    user_id: uuid.UUID, actor: CurrentUserDep, session: DbSessionDep
) -> FollowResponse:
    return await SocialService(session).unfollow_user(actor, user_id)


@router.post("/connections/request", response_model=ConnectionResponse)
async def request_connection(
    payload: ConnectionRequestCreate, actor: CurrentUserDep, session: DbSessionDep
) -> ConnectionResponse:
    res = await SocialService(session).request_connection(actor, payload.target_user_id)
    await live_hub.broadcast("connection.updated", res.model_dump(mode="json"))
    return res


@router.post("/connections/{connection_id}/respond", response_model=ConnectionResponse)
async def respond_connection(
    connection_id: uuid.UUID,
    payload: ConnectionRespondRequest,
    actor: CurrentUserDep,
    session: DbSessionDep,
) -> ConnectionResponse:
    res = await SocialService(session).respond_connection(actor, connection_id, payload.status)
    await live_hub.broadcast("connection.updated", res.model_dump(mode="json"))
    return res


@router.delete("/connections/{target_user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_connection(
    target_user_id: uuid.UUID, actor: CurrentUserDep, session: DbSessionDep
) -> Response:
    await SocialService(session).remove_connection(actor, target_user_id)
    await live_hub.broadcast(
        "connection.updated",
        {
            "requester_user_id": str(actor.id),
            "addressee_user_id": str(target_user_id),
            "status": "REMOVED",
        },
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/connections/directory", response_model=DirectoryPageResponse)
async def connections_directory(
    viewer: CurrentUserDep,
    session: DbSessionDep,
    tier: str = Query(default="suggested", pattern="^(suggested|recommended|connected)$"),
    limit: int = Query(default=15, ge=1, le=50),
    cursor: str | None = None,
) -> DirectoryPageResponse:
    return await SocialService(session).list_connections_directory(
        viewer.id, tier=tier, limit=limit, cursor=cursor
    )


@router.get("/explore", response_model=ExploreResponse)
async def explore(viewer: CurrentUserDep, session: DbSessionDep) -> ExploreResponse:
    return await SocialService(session).explore(viewer)


@router.get("/search", response_model=SearchResponse)
async def search(
    viewer: CurrentUserDep,
    session: DbSessionDep,
    q: str = Query(min_length=1, max_length=120),
) -> SearchResponse:
    return await SocialService(session).search(viewer, q)


@router.post("/posts", response_model=PostResponse, status_code=status.HTTP_201_CREATED)
async def create_post(
    payload: PostCreateRequest, author: CurrentUserDep, session: DbSessionDep
) -> PostResponse:
    created = await SocialService(session).create_post(author, payload)
    await live_hub.broadcast("post.created", created.model_dump(mode="json"))
    return created


@router.get("/posts", response_model=list[PostResponse])
async def list_posts(
    viewer: CurrentUserDep,
    session: DbSessionDep,
    category: str | None = None,
    tab: str = Query(default="trending", pattern="^(trending|connections)$"),
    q: str | None = None,
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
) -> list[PostResponse]:
    return await SocialService(session).list_posts(
        viewer.id, category=category, tab=tab, q=q, limit=limit, offset=offset
    )


@router.get("/posts/feed", response_model=FeedPageResponse)
async def list_posts_feed(
    viewer: CurrentUserDep,
    session: DbSessionDep,
    category: str | None = None,
    tab: str = Query(default="trending", pattern="^(trending|connections)$"),
    q: str | None = None,
    limit: int = Query(default=15, ge=1, le=50),
    cursor: str | None = None,
) -> FeedPageResponse:
    return await SocialService(session).list_posts_feed(
        viewer.id, category=category, tab=tab, q=q, limit=limit, cursor=cursor
    )


@router.get("/posts/{post_id}", response_model=PostResponse)
async def get_post(
    post_id: uuid.UUID, viewer: CurrentUserDep, session: DbSessionDep
) -> PostResponse:
    return await SocialService(session).get_post(post_id, viewer.id)


@router.delete("/posts/{post_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_post(
    post_id: uuid.UUID, actor: CurrentUserDep, session: DbSessionDep
) -> Response:
    await SocialService(session).delete_post(post_id, actor)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/posts/{post_id}/reactions", response_model=ReactionToggleResponse)
async def toggle_reaction(
    post_id: uuid.UUID,
    payload: ReactionToggleRequest,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> ReactionToggleResponse:
    res = await SocialService(session).toggle_reaction(post_id, user, payload.kind)
    ws_payload: dict[str, object] = {
        "post_id": str(post_id),
        "kind": res.kind.value,
        "count": res.count,
    }
    if res.kind.value == "LIKE":
        ws_payload["likes_count"] = res.count
    await live_hub.broadcast("post.reaction.updated", ws_payload)
    return res


@router.post(
    "/posts/{post_id}/comments",
    response_model=CommentResponse,
    status_code=status.HTTP_201_CREATED,
)
async def add_comment(
    post_id: uuid.UUID,
    payload: CommentCreateRequest,
    author: CurrentUserDep,
    session: DbSessionDep,
) -> CommentResponse:
    res = await SocialService(session).add_comment(post_id, author, payload)
    await live_hub.broadcast(
        "post.comment.created",
        {"post_id": str(post_id), "comment": res.model_dump(mode="json")},
    )
    return res


@router.get("/posts/{post_id}/comments", response_model=list[CommentResponse])
async def list_comments(
    post_id: uuid.UUID, _: CurrentUserDep, session: DbSessionDep
) -> list[CommentResponse]:
    return await SocialService(session).list_comments(post_id)


@router.post("/startups", response_model=StartupResponse, status_code=status.HTTP_201_CREATED)
async def create_startup(
    payload: StartupCreateRequest, owner: CurrentUserDep, session: DbSessionDep
) -> StartupResponse:
    return await SocialService(session).create_startup(owner, payload)


@router.get("/startups", response_model=list[StartupResponse])
async def list_startups(
    _: CurrentUserDep,
    session: DbSessionDep,
    limit: int = Query(default=20, ge=1, le=50),
) -> list[StartupResponse]:
    return await SocialService(session).list_startups(limit=limit)


@router.post("/sprints", response_model=SprintResponse, status_code=status.HTTP_201_CREATED)
async def create_sprint(
    payload: SprintCreateRequest, owner: CurrentUserDep, session: DbSessionDep
) -> SprintResponse:
    return await SocialService(session).create_sprint(owner, payload)


@router.get("/sprints", response_model=list[SprintResponse])
async def list_sprints(
    viewer: CurrentUserDep,
    session: DbSessionDep,
    owner_user_id: uuid.UUID | None = None,
) -> list[SprintResponse]:
    return await SocialService(session).list_sprints(owner_user_id or viewer.id)


@router.patch("/sprints/{sprint_id}", response_model=SprintResponse)
async def update_sprint(
    sprint_id: uuid.UUID,
    payload: SprintUpdateRequest,
    actor: CurrentUserDep,
    session: DbSessionDep,
) -> SprintResponse:
    return await SocialService(session).update_sprint(sprint_id, actor, payload)


@router.post(
    "/media/upload-url",
    response_model=MediaUploadResponse,
    status_code=status.HTTP_201_CREATED,
)
async def request_media_upload(
    payload: MediaUploadRequest, owner: CurrentUserDep, session: DbSessionDep
) -> MediaUploadResponse:
    return await SocialService(session).request_media_upload(owner, payload)
