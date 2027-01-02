// SprintX Isolated Admin Portal — Live WebSocket Sync to Android / iOS / Web
const API_BASE = "http://127.0.0.1:8000/api/v1";
const WS_URL = "ws://127.0.0.1:8000/api/v1/admin/ws/live";

let ws = null;
let currentTab = "analytics";
let currentSettingsSubtab = "appearance";
let currentOfferScope = "MEMBERSHIP";
let currentBookingSubtab = "mentors"; // mentors | events
let showEmailOutbox = false;
let activeReviewAppId = null;
let reviewDraftChecks = {
  id_name_match: false,
  id_doc_valid: false,
  edu_verified: false,
  profile_authentic: false,
};

const VERIFIED_3D_BADGE = `<span class="verified-3d-wrap"><svg class="verified-3d-svg" viewBox="0 0 28 28" aria-hidden="true"><defs><radialGradient id="v3dGrad" cx="35%" cy="28%" r="72%"><stop offset="0%" stop-color="#4ade80"/><stop offset="48%" stop-color="#16a34a"/><stop offset="100%" stop-color="#14532d"/></radialGradient></defs><circle cx="14" cy="14" r="12" fill="url(#v3dGrad)"/><ellipse cx="11" cy="8.5" rx="5.5" ry="2.8" fill="rgba(255,255,255,0.42)"/><path d="M9.2 14.3l3.1 3.1 6.5-6.6" fill="none" stroke="#fff" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/></svg><span>Verified</span></span>`;

const CHECK_MINI_SVG = `<svg class="check-mini-svg" viewBox="0 0 16 16" aria-hidden="true"><circle cx="8" cy="8" r="7" fill="#16a34a"/><path d="M4.8 8.2l2.1 2.1 4.3-4.4" fill="none" stroke="#fff" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

const state = {
  settings: {
    pilot_max_bookings_per_user_day: 3,
    mentor_commission_top_percent: 15,
    mentor_commission_standard_percent: 10,
    mentor_cancel_refund_hours: 24,
  },
  approvals: [
    { id: "u101", name: "Rohan Verma", role: "Investor (Angel)", city: "Hyderabad", status: "PENDING" },
    { id: "u102", name: "Sneha Reddy", role: "Mentor Applicant", city: "Bengaluru", status: "PENDING" },
    { id: "u103", name: "Karthik Nair", role: "Founder Sign-in", city: "Mumbai", status: "PENDING" },
  ],
  mentors: [
    { id: "m1", name: "Arjun Mehta", role: "Partner · Deccan Ventures", hourly: 1500, daily: 4500, verified: true, top: true, rating: 4.9 },
    { id: "m2", name: "Ananya Rao", role: "Ex-VP Product · FinStack", hourly: 1000, daily: 3000, verified: true, top: false, rating: 4.7 },
    { id: "m3", name: "Vikramaditya Nair", role: "Founder · CloudScale AI", hourly: 2500, daily: 8000, verified: true, top: true, rating: 4.9 },
    { id: "m4", name: "Meera Krishnan", role: "Program Lead · T-Hub", hourly: 800, daily: 2400, verified: true, top: false, rating: 4.6 },
  ],
  investors: [
    { id: "i1", name: "Deccan Ventures", stage: "Seed – Series A", city: "Hyderabad", verified: true },
    { id: "i2", name: "Bharat Angels", stage: "Pre-Seed", city: "Bengaluru", verified: true },
    { id: "i3", name: "Coastal Capital", stage: "Seed", city: "Visakhapatnam", verified: false },
  ],
  hubs: [
    { id: "h1", name: "T-Hub Phase 2", city: "Hyderabad", type: "INCUBATOR", status: "LIVE" },
    { id: "h2", name: "NSRCEL IIMB", city: "Bengaluru", type: "ACCELERATOR", status: "LIVE" },
    { id: "h3", name: "WE Hub", city: "Hyderabad", type: "INNOVATION_HUB", status: "LIVE" },
  ],
  events: [],
  bookings: [
    { id: "bk1", user: "Sandeep", mentor: "Arjun Mehta", slot: "27 Dec · 10:30 AM", amount: 1500, feePct: 15, status: "CONFIRMED", sync: `<span class="sync-pair">${CHECK_MINI_SVG} Meet · ${CHECK_MINI_SVG} Notion</span>` },
    { id: "bk2", user: "Priya", mentor: "Ananya Rao", slot: "30 Dec · 03:30 PM", amount: 1000, feePct: 10, status: "CONFIRMED", sync: `<span class="sync-pair">${CHECK_MINI_SVG} Meet · ${CHECK_MINI_SVG} Notion</span>` },
  ],
  membershipPlans: [
    { id: "free", code: "free", name: "Free", tagline: "Start your SprintX founder journey", monthly: 0, yearly: 0, mentorDiscountPct: 0, badge: "—", active: true, subscribers: 412 },
    { id: "pro", code: "pro", name: "Pro", tagline: "Built for active founders & builders", monthly: 299, yearly: 2499, mentorDiscountPct: 10, badge: "PRO", active: true, subscribers: 64 },
    { id: "scale", code: "scale", name: "Scale", tagline: "For startups raising & mentoring at scale", monthly: 799, yearly: 6999, mentorDiscountPct: 15, badge: "SCALE", active: true, subscribers: 12 },
  ],
  offers: [
    { id: "of1", title: "New Year Membership Pass", code: "NYMEM25", scope: "MEMBERSHIP", kind: "PERCENT", value: 25, active: true },
    { id: "of2", title: "Founder Annual Upgrade", code: "PRO500", scope: "MEMBERSHIP", kind: "FLAT_INR", value: 500, active: true },
    { id: "of3", title: "Festive Mentor & Event Bundle", code: "FEST200", scope: "MENTORS_EVENTS_OTHER", kind: "FLAT_INR", value: 200, active: true },
    { id: "of4", title: "Demo Day Early Bird", code: "DEMO15", scope: "MENTORS_EVENTS_OTHER", kind: "PERCENT", value: 15, active: true },
  ],
  moderationUsers: [
    { id: "u201", name: "SpamAccount99", email: "spam99@test.com", reportRef: "RPT-2026-09", reason: "Abusive replies in NC", status: "ACTIVE" },
    { id: "u202", name: "FakeVC_Desk", email: "fakevc@test.com", reportRef: "RPT-2026-11", reason: "Impersonating investor", status: "ACTIVE" },
    { id: "u203", name: "Kiran Founder", email: "kiran@startup.in", reportRef: "—", reason: "Clean record", status: "ACTIVE" },
  ],
  archivedSnapshots: [],
  emailLogs: [],
  eventTickets: [],
  trackingKpis: null,
  policies: {
    privacy_policy: {
      title: "Privacy Policy",
      version: "1.2",
      content: "SprintX collects minimal identity and booking metadata. OAuth tokens are encrypted server-side. Card numbers/CVV are never stored by SprintX.",
    },
    terms_conditions: {
      title: "Terms & Conditions",
      version: "1.1",
      content: "All mentor sessions booked >24 hours ahead qualify for full refund. Top mentors carry 15% fee; standard mentors 10%. Misconduct leads to suspension.",
    },
    safety_abuse_policy: {
      title: "Safety & Enforcement Policy",
      version: "1.0",
      content: "Reported abuse follows strict escalation: Warning -> Suspension (7/30 days) -> Force Removal -> Account Deletion. Last state snapshots are retained privately for 90 days for legal & safety audits.",
    },
  },
};

function showToast(msg) {
  const el = document.getElementById("toast");
  el.textContent = msg;
  el.classList.remove("hidden");
  clearTimeout(window.__toastTimer);
  window.__toastTimer = setTimeout(() => el.classList.add("hidden"), 2800);
}

function escHtml(val) {
  return String(val ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function isPendingStatus(s) {
  return s === "PENDING" || s === "PENDING_REVIEW" || s === "UNDER_REVIEW";
}

function updateApprovalsBadge() {
  const badge = document.getElementById("approvals-badge");
  if (!badge) return;
  const pendingCount = state.approvals.filter((a) => isPendingStatus(a.status)).length;
  badge.textContent = String(pendingCount);
  badge.style.display = pendingCount > 0 ? "" : "none";
}

function upsertMentor(m) {
  if (!m || !m.id) return;
  const idx = state.mentors.findIndex((x) => x.id === m.id);
  if (idx >= 0) {
    state.mentors[idx] = { ...state.mentors[idx], ...m };
  } else {
    state.mentors.unshift({
      id: m.id,
      name: m.name,
      role: m.role || "Verified Mentor",
      hourly: Number(m.hourly) || 1000,
      daily: Number(m.daily) || 3000,
      verified: Boolean(m.verified),
      top: Boolean(m.top),
      rating: m.rating || 5.0,
      setup_status: m.setup_status || "SETUP_PENDING",
    });
  }
}

async function loadAdminApplications() {
  try {
    const resp = await fetch(`${API_BASE}/admin/applications`);
    if (!resp.ok) return;
    const data = await resp.json();
    if (Array.isArray(data.applications)) {
      [...data.applications].reverse().forEach((a) => {
        upsertApproval(a);
        if ((a.status === "APPROVED" || a.status === "LIVE") && a.approved_mentor_id) {
          upsertMentor({
            id: a.approved_mentor_id,
            name: a.full_name || a.name,
            role: a.company_role || a.company || "Verified Mentor",
            hourly: a.hourly_inr || 1000,
            daily: a.daily_inr || 3000,
            verified: true,
            top: false,
            rating: 5.0,
            setup_status: a.status === "LIVE" ? "LIVE" : "SETUP_PENDING",
          });
        }
      });
    }
    if (Array.isArray(data.email_logs)) {
      state.emailLogs = data.email_logs;
    }
    updateApprovalsBadge();
    if (currentTab === "approvals" || currentTab === "mentors" || currentTab === "analytics") {
      renderTab(currentTab);
    }
  } catch (_) { }
}

function upsertApproval(item) {
  if (!item || !item.id) return false;
  const idx = state.approvals.findIndex((a) => a.id === item.id);
  if (idx >= 0) {
    state.approvals[idx] = { ...state.approvals[idx], ...item };
    return false;
  }
  state.approvals.unshift(item);
  return true;
}

function connectWebSocket() {
  const dot = document.getElementById("ws-dot");
  const text = document.getElementById("ws-status-text");
  try {
    ws = new WebSocket(WS_URL);
    ws.onopen = () => {
      dot.className = "dot online";
      text.textContent = "Live WS Connected";
    };
    ws.onmessage = (evt) => {
      try {
        const msg = JSON.parse(evt.data);
        if (msg.type === "connected") {
          if (msg.payload?.settings) {
            state.settings = { ...state.settings, ...msg.payload.settings };
          }
          if (Array.isArray(msg.payload?.approvals)) {
            [...msg.payload.approvals].reverse().forEach((a) => upsertApproval(a));
            updateApprovalsBadge();
          }
          loadAdminApplications();
        } else if (msg.type === "mentor.application.submitted" && msg.payload) {
          const added = upsertApproval(msg.payload);
          updateApprovalsBadge();
          if (added) {
            showToast(`New mentor KYC: ${msg.payload.name || "Applicant"} (${msg.payload.reference_code || "Pending"})`);
          }
          if (currentTab === "approvals" || currentTab === "analytics") {
            renderTab(currentTab);
          }
        } else if (msg.type === "mentor.application.updated" && msg.payload) {
          upsertApproval(msg.payload);
          updateApprovalsBadge();
          if (currentTab === "approvals" || currentTab === "analytics") {
            renderTab(currentTab);
          }
        } else if ((msg.type === "mentor.promoted" || msg.type === "mentor.live") && msg.payload) {
          upsertMentor(msg.payload);
          showToast(
            msg.type === "mentor.live"
              ? `${msg.payload.name} is now LIVE in Mentors!`
              : `${msg.payload.name} promoted to Mentors & Rates!`
          );
          if (currentTab === "mentors" || currentTab === "analytics") {
            renderTab(currentTab);
          }
        } else if (msg.type === "event.catalog.updated" && msg.payload) {
          upsertCatalogEvent(msg.payload);
          showToast(`Event updated live: ${msg.payload.title} (${msg.payload.status})`);
          if (currentTab === "events" || currentTab === "analytics") {
            renderTab(currentTab);
          }
        } else if (msg.type === "event.cancelled" && msg.payload) {
          showToast(`Event cancelled: ${msg.payload.title} (${msg.payload.refunded_tickets || 0} ticket(s) 100% refunded)`);
          loadAdminEvents();
          loadAdminTracking();
        } else if (msg.type === "event.ticket.updated" && msg.payload) {
          upsertEventTicket(msg.payload);
          showToast(`Event ticket ${msg.payload.ticket_code} → ${msg.payload.status}`);
          if (currentTab === "bookings" || currentTab === "analytics") {
            renderTab(currentTab);
          }
        } else if (msg.type === "mentor.booking.updated" && msg.payload) {
          upsertMentorBooking(msg.payload);
          showToast(`Booking ${msg.payload.booking_ref} → ${msg.payload.status}`);
          if (currentTab === "bookings" || currentTab === "analytics") {
            renderTab(currentTab);
          }
        } else if (msg.type === "email.logged" && msg.payload) {
          const exists = state.emailLogs.some((e) => e.id === msg.payload.id);
          if (!exists) state.emailLogs.unshift(msg.payload);
          if (showEmailOutbox && currentTab === "approvals") {
            renderTab("approvals");
          }
        } else if (msg.type === "approval.updated" && msg.payload?.id) {
          const item = state.approvals.find((a) => a.id === msg.payload.id);
          if (item && msg.payload.status) {
            item.status = msg.payload.status;
            updateApprovalsBadge();
            if (currentTab === "approvals" || currentTab === "analytics") {
              renderTab(currentTab);
            }
          }
        }
      } catch (_) { }
    };
    ws.onclose = () => {
      dot.className = "dot offline";
      text.textContent = "WS Reconnecting…";
      setTimeout(connectWebSocket, 3500);
    };
  } catch (_) {
    dot.className = "dot offline";
    text.textContent = "Offline Preview Mode";
  }
}

async function pushLiveBroadcast(eventType, payload, label) {
  try {
    const resp = await fetch(`${API_BASE}/admin/local-sync`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ event_type: eventType, payload }),
    });
    if (resp.ok) {
      const data = await resp.json();
      const count = data.notified_clients ?? 0;
      showToast(`✓ Live pushed to ${count} client(s): ${label}`);
      document.getElementById("sync-badge").textContent = `Live · ${data.live_ws_clients ?? count} connected`;
      return;
    }
  } catch (_) { }
  showToast(`Saved locally (API offline): ${label}`);
}

function renderAnalytics() {
  const localRev = state.bookings
    .filter((b) => b.status === "CONFIRMED")
    .reduce((acc, b) => acc + b.amount, 0);
  const k = state.trackingKpis;
  const revenue = k && k.total_revenue_inr > 0 ? k.total_revenue_inr : localRev;
  const validTickets = k ? k.valid_event_tickets : (state.eventTickets?.length || 0);
  const pendingCount = state.approvals.filter((a) => isPendingStatus(a.status)).length;

  return `
    <div class="kpi-grid">
      <div class="glass-card kpi-card">
        <div class="kpi-label">Active Users</div>
        <div class="kpi-value">1,284</div>
        <div class="kpi-delta">+18% this week</div>
      </div>
      <div class="glass-card kpi-card">
        <div class="kpi-label">Verified Mentors</div>
        <div class="kpi-value">${state.mentors.filter((m) => m.verified).length}/${state.mentors.length}</div>
        <div class="kpi-delta">Top 15% · Std 10%</div>
      </div>
      <div class="glass-card kpi-card">
        <div class="kpi-label">Pending Approvals</div>
        <div class="kpi-value">${pendingCount}</div>
        <div class="kpi-delta">${validTickets} valid event pass(es)</div>
      </div>
      <div class="glass-card kpi-card">
        <div class="kpi-label">Confirmed Revenue (INR)</div>
        <div class="kpi-value">₹${revenue.toLocaleString("en-IN")}</div>
        <div class="kpi-delta">Events + Mentors live sync</div>
      </div>
    </div>
    <div class="glass-card table-card">
      <h3 style="margin-bottom:14px;">Weekly Booking & Sign-up Trend</h3>
      <svg viewBox="0 0 600 150" style="width:100%;height:150px;">
        <polyline fill="none" stroke="#7c3aed" stroke-width="3.5" points="20,120 110,98 200,104 290,72 380,58 470,42 580,22" />
        <polyline fill="none" stroke="#10b981" stroke-width="3" stroke-dasharray="6,4" points="20,130 110,115 200,92 290,88 380,70 470,56 580,38" />
        <text x="20" y="146" fill="#94a3b8" font-size="11">Mon</text>
        <text x="110" y="146" fill="#94a3b8" font-size="11">Tue</text>
        <text x="200" y="146" fill="#94a3b8" font-size="11">Wed</text>
        <text x="290" y="146" fill="#94a3b8" font-size="11">Thu</text>
        <text x="380" y="146" fill="#94a3b8" font-size="11">Fri</text>
        <text x="470" y="146" fill="#94a3b8" font-size="11">Sat</text>
        <text x="560" y="146" fill="#94a3b8" font-size="11">Sun</text>
      </svg>
      <p class="muted xs" style="margin-top:6px;">Purple = Sign-ups · Green dashed = Mentorship bookings</p>
    </div>
  `;
}

function statusBadgeClass(status) {
  if (status === "APPROVED" || status === "LIVE") return "badge-green";
  if (status === "REJECTED") return "badge-red";
  return "badge-amber";
}

function renderApprovals() {
  const rows = state.approvals
    .map((a) => {
      const isKycApp = Boolean(a.reference_code);
      const kycMeta = isKycApp
        ? `<div style="margin-top:4px;"><span class="kyc-chip">${escHtml(a.govt_id_type || "ID")} · ${escHtml(a.govt_id_masked || "—")}</span></div>`
        : "";
      const eduMeta = isKycApp && a.education_degree
        ? `<div class="muted xs">${escHtml(a.education_degree)} · ${escHtml(a.education_institution || "")}</div>`
        : "";
      const actions = isKycApp
        ? `<button class="btn-primary sm" onclick="openReviewDrawer('${escHtml(a.id)}')">Review KYC</button>`
        : `<button class="btn-green" onclick="updateApproval('${escHtml(a.id)}','APPROVED')">Approve</button>
           <button class="btn-red" onclick="updateApproval('${escHtml(a.id)}','REJECTED')">Reject</button>`;
      return `
      <tr>
        <td>
          <strong>${escHtml(a.name)}</strong>
          ${isKycApp ? `<div class="muted xs">${escHtml(a.reference_code)} · ${escHtml(a.email || "")}</div>` : ""}
          ${a.company ? `<div class="muted xs">${escHtml(a.company)}</div>` : ""}
        </td>
        <td>${escHtml(a.role)}${kycMeta}${eduMeta}</td>
        <td>${escHtml(a.city)}</td>
        <td><span class="${statusBadgeClass(a.status)}">${escHtml(a.status)}</span></td>
        <td>${actions}</td>
      </tr>`;
    })
    .join("");

  const outboxHtml = showEmailOutbox
    ? `
    <div class="glass-card table-card" style="margin-top:14px;">
      <div class="approval-toolbar">
        <div>
          <strong>Email Outbox (Dev Preview / Audit Log)</strong>
          <div class="muted xs">Shows dual emails sent to Applicant & Admin. Configure SMTP_* in .env for live inbox delivery.</div>
        </div>
        <span class="badge-green">${state.emailLogs.length} email(s)</span>
      </div>
      ${
        state.emailLogs.length === 0
          ? `<p class="muted sm">No emails dispatched yet. Submit a Mentor KYC application from the app to trigger dual emails.</p>`
          : state.emailLogs
              .slice(0, 15)
              .map(
                (e) => `
        <div class="drawer-section" style="margin-bottom:10px;">
          <div style="display:flex;justify-content:space-between;gap:10px;align-items:center;">
            <div>
              <span class="kyc-chip">${escHtml(e.recipient_role)}</span>
              <strong style="margin-left:6px;font-size:13px;">${escHtml(e.subject)}</strong>
              <div class="muted xs">To: ${escHtml(e.recipient_email)} · Ref: ${escHtml(e.related_ref || "—")}</div>
            </div>
            <span class="${e.status === "SENT" ? "badge-green" : e.status === "FAILED" ? "badge-red" : "badge-amber"}">${escHtml(e.status)}</span>
          </div>
          <div class="email-pre">${escHtml(e.body_preview)}</div>
        </div>`
              )
              .join("")
      }
    </div>`
    : "";

  return `
    <div class="approval-toolbar">
      <div class="muted sm">Verify Govt ID & education credentials inside <strong>Review KYC</strong> before promoting to Mentors &amp; Rates.</div>
      <div style="display:flex;gap:8px;">
        <button class="btn-ghost" onclick="loadAdminApplications()">Refresh Queue</button>
        <button class="btn-ghost" onclick="toggleEmailOutbox()">${showEmailOutbox ? "Hide" : "Show"} Email Outbox (${state.emailLogs.length})</button>
      </div>
    </div>
    <div class="glass-card table-card">
      <table>
        <thead><tr><th>Applicant</th><th>Requested Role &amp; KYC</th><th>City</th><th>Status</th><th>Action</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>
    ${outboxHtml}`;
}

function renderReviewDrawer() {
  const root = document.getElementById("drawer-root");
  if (!root) return;
  const app = state.approvals.find((a) => a.id === activeReviewAppId);
  if (!app) {
    root.innerHTML = "";
    return;
  }
  const allChecked =
    reviewDraftChecks.id_name_match &&
    reviewDraftChecks.id_doc_valid &&
    reviewDraftChecks.edu_verified &&
    reviewDraftChecks.profile_authentic;

  const docLink = (kind, label, docName, exists) =>
    exists
      ? `<a class="btn-ghost" style="display:inline-block;margin-top:8px;text-decoration:none;" target="_blank" rel="noopener" href="${API_BASE}/admin/applications/${encodeURIComponent(app.id)}/doc/${kind}">View ${label} (${escHtml(docName || kind)})</a>`
      : `<div class="muted xs" style="margin-top:6px;">No file attached — verify manually via reference/LinkedIn.</div>`;

  root.innerHTML = `
    <div class="drawer-overlay" onclick="if(event.target===this) closeReviewDrawer()">
      <div class="kyc-drawer">
        <div class="drawer-head">
          <div>
            <span class="kyc-chip">${escHtml(app.reference_code)}</span>
            <h3 style="margin:6px 0 2px;">${escHtml(app.full_name || app.name)}</h3>
            <div class="muted xs">${escHtml(app.company_role || app.company || "")} · ${escHtml(app.city)}</div>
          </div>
          <button class="btn-ghost" onclick="closeReviewDrawer()">✕</button>
        </div>

        <div class="drawer-section">
          <h4>Applicant &amp; Profile Summary</h4>
          <div class="kv-grid">
            <div><span class="kv-label">Email</span>${escHtml(app.email || "—")}</div>
            <div><span class="kv-label">Phone</span>${escHtml(app.phone || "—")}</div>
            <div><span class="kv-label">Proposed Rate</span>₹${escHtml(app.hourly_inr || 1000)}/hr · ₹${escHtml(app.daily_inr || 3000)}/day</div>
            <div><span class="kv-label">Experience</span>${escHtml(app.experience_years ?? 1)} yrs</div>
          </div>
          ${app.linkedin_url ? `<div style="margin-top:8px;font-size:12px;"><span class="kv-label">LinkedIn / Portfolio</span><a href="${escHtml(app.linkedin_url)}" target="_blank" rel="noopener">${escHtml(app.linkedin_url)}</a></div>` : ""}
          ${app.bio ? `<div style="margin-top:8px;font-size:12.5px;"><span class="kv-label">Bio</span>${escHtml(app.bio)}</div>` : ""}
        </div>

        <div class="drawer-section">
          <h4>Govt ID Proof (Masked Only)</h4>
          <div class="kv-grid">
            <div><span class="kv-label">Document Type</span><strong>${escHtml(app.govt_id_type || "—")}</strong></div>
            <div><span class="kv-label">Masked Number</span><strong>${escHtml(app.govt_id_masked || "—")}</strong></div>
          </div>
          ${docLink("govt_id", "Govt ID", app.govt_id_doc_name, app.has_govt_id_doc)}
        </div>

        <div class="drawer-section">
          <h4>Education Background</h4>
          <div class="kv-grid">
            <div><span class="kv-label">Degree</span><strong>${escHtml(app.education_degree || "—")}</strong></div>
            <div><span class="kv-label">Year</span>${escHtml(app.education_year || "—")}</div>
          </div>
          <div style="margin-top:6px;font-size:12.5px;"><span class="kv-label">Institution / University</span>${escHtml(app.education_institution || "—")}</div>
          ${docLink("education", "Degree Certificate", app.education_doc_name, app.has_education_doc)}
        </div>

        <div class="drawer-section">
          <h4>Verification Checklist (All 4 Required to Approve)</h4>
          <div class="check-list">
            <label class="check-item"><input type="checkbox" ${reviewDraftChecks.id_name_match ? "checked" : ""} onchange="toggleKycCheck('id_name_match', this.checked)" /> Govt ID matches applicant name</label>
            <label class="check-item"><input type="checkbox" ${reviewDraftChecks.id_doc_valid ? "checked" : ""} onchange="toggleKycCheck('id_doc_valid', this.checked)" /> Govt ID document is clear &amp; valid</label>
            <label class="check-item"><input type="checkbox" ${reviewDraftChecks.edu_verified ? "checked" : ""} onchange="toggleKycCheck('edu_verified', this.checked)" /> Education background verified</label>
            <label class="check-item"><input type="checkbox" ${reviewDraftChecks.profile_authentic ? "checked" : ""} onchange="toggleKycCheck('profile_authentic', this.checked)" /> Role, experience &amp; LinkedIn authentic</label>
          </div>
        </div>

        <div class="drawer-section">
          <h4>Reviewer Notes (Sent in Email for Feedback / Reject)</h4>
          <textarea id="kyc-reviewer-notes" class="drawer-textarea" placeholder="Add verification remarks or reason for requesting changes / rejecting…">${escHtml(app.reviewer_notes || "")}</textarea>
        </div>

        <div class="drawer-actions">
          <button class="btn-green" ${allChecked ? "" : "disabled"} onclick="submitKycReview('APPROVED')">Approve &amp; Add to Mentors</button>
          <button class="btn-ghost" onclick="submitKycReview('CHANGES_REQUESTED')">Request Changes</button>
          <button class="btn-red" onclick="submitKycReview('REJECTED')">Reject</button>
        </div>
      </div>
    </div>
  `;
}

window.toggleEmailOutbox = () => {
  showEmailOutbox = !showEmailOutbox;
  renderTab("approvals");
};
window.openReviewDrawer = (id) => {
  const app = state.approvals.find((a) => a.id === id);
  if (!app) return;
  activeReviewAppId = id;
  reviewDraftChecks = {
    id_name_match: Boolean(app.checks?.id_name_match),
    id_doc_valid: Boolean(app.checks?.id_doc_valid),
    edu_verified: Boolean(app.checks?.edu_verified),
    profile_authentic: Boolean(app.checks?.profile_authentic),
  };
  renderReviewDrawer();
};
window.closeReviewDrawer = () => {
  activeReviewAppId = null;
  renderReviewDrawer();
};
window.toggleKycCheck = (key, checked) => {
  reviewDraftChecks[key] = Boolean(checked);
  const notesEl = document.getElementById("kyc-reviewer-notes");
  const savedNotes = notesEl ? notesEl.value : "";
  renderReviewDrawer();
  const nextNotes = document.getElementById("kyc-reviewer-notes");
  if (nextNotes) nextNotes.value = savedNotes;
};
window.submitKycReview = async (action) => {
  if (!activeReviewAppId) return;
  const notesEl = document.getElementById("kyc-reviewer-notes");
  const notes = notesEl ? notesEl.value.trim() : "";
  if ((action === "REJECTED" || action === "CHANGES_REQUESTED") && notes.length < 4) {
    showToast("Please add reviewer notes/reason before sending feedback.");
    return;
  }
  try {
    const resp = await fetch(`${API_BASE}/admin/applications/${encodeURIComponent(activeReviewAppId)}/review`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        action,
        checks: reviewDraftChecks,
        reviewer_notes: notes,
        reviewer_name: "SprintX Admin Desk",
      }),
    });
    const data = await resp.json();
    if (!resp.ok) {
      showToast(data.detail || "Review failed");
      return;
    }
    if (data.application) upsertApproval(data.application);
    if (data.promoted_mentor) upsertMentor(data.promoted_mentor);
    if (data.email_sent) {
      const exists = state.emailLogs.some((e) => e.id === data.email_sent.id);
      if (!exists) state.emailLogs.unshift(data.email_sent);
    }
    updateApprovalsBadge();
    closeReviewDrawer();
    renderTab(currentTab);
    showToast(
      action === "APPROVED"
        ? `Approved! Added to Mentors & Rates + Approval email sent.`
        : `Updated → ${action} & email sent to applicant.`
    );
  } catch (err) {
    showToast("Could not reach Core API (:8000).");
  }
};
window.loadAdminApplications = loadAdminApplications;

function renderMentors() {
  const rows = state.mentors
    .map(
      (m) => `
      <tr>
        <td><strong>${escHtml(m.name)}</strong>${m.setup_status ? `<span class="setup-pill ${m.setup_status === "LIVE" ? "live" : ""}">${m.setup_status === "LIVE" ? "Live" : "Setup Pending"}</span>` : ""}<div class="muted xs">${escHtml(m.role)}</div></td>
        <td><input class="inline-input" type="number" id="hr-${m.id}" value="${m.hourly}" /></td>
        <td><input class="inline-input" type="number" id="dy-${m.id}" value="${m.daily}" /></td>
        <td><span class="${m.top ? "badge-amber" : "badge-green"}">${m.top ? "Top · 15%" : "Std · 10%"}</span></td>
        <td>${m.verified ? VERIFIED_3D_BADGE : `<span class="badge-amber">Pending</span>`}</td>
        <td>
          <button class="btn-green" onclick="saveMentor('${m.id}')">Save & Sync</button>
          <button class="btn-ghost" onclick="toggleMentorTop('${m.id}')">Toggle 15%/10%</button>
        </td>
      </tr>`
    )
    .join("");
  return `
    <div class="glass-card table-card">
      <p class="muted sm" style="margin-bottom:12px;">Rates are in INR (₹). Backend automatically stores integer paise & broadcasts changes to all user apps.</p>
      <table>
        <thead><tr><th>Mentor</th><th>Hourly (₹)</th><th>Daily (₹)</th><th>Commission</th><th>Badge</th><th>Actions</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>`;
}

function renderInvestors() {
  const rows = state.investors
    .map(
      (i) => `
      <tr>
        <td><strong>${i.name}</strong></td>
        <td>${i.stage}</td>
        <td>${i.city}</td>
        <td>${i.verified ? VERIFIED_3D_BADGE : `<span class="badge-amber">Pending</span>`}</td>
        <td><button class="btn-green" onclick="toggleInvestor('${i.id}')">${i.verified ? "Unverify" : "Verify"}</button></td>
      </tr>`
    )
    .join("");
  return `<div class="glass-card table-card"><table><thead><tr><th>Investor</th><th>Stage</th><th>City</th><th>Status</th><th>Action</th></tr></thead><tbody>${rows}</tbody></table></div>`;
}

function renderHubs() {
  const rows = state.hubs
    .map(
      (h) => `<tr><td><strong>${h.name}</strong></td><td>${h.city}</td><td>${h.type}</td><td><span class="badge-green">${h.status}</span></td></tr>`
    )
    .join("");
  return `<div class="glass-card table-card"><table><thead><tr><th>Hub Name</th><th>City</th><th>Type</th><th>Status</th></tr></thead><tbody>${rows}</tbody></table></div>`;
}

const EVENT_CITY_COORDS = {
  Hyderabad: { lat: 17.4348, lng: 78.3845 },
  Bengaluru: { lat: 12.9716, lng: 77.5946 },
  Chennai: { lat: 12.9915, lng: 80.2417 },
  Mumbai: { lat: 19.0760, lng: 72.8777 },
  Delhi: { lat: 28.6139, lng: 77.2090 },
  Online: { lat: 17.4348, lng: 78.3845 },
};

const EVENT_BANNER_PRESETS = [
  ["assets/images/event_ai_robotics.jpg", "AI & Robotics Hub"],
  ["assets/images/event_healthcare.jpg", "Healthcare Roundtable"],
  ["assets/images/event_demo_day.jpg", "Founder Demo Day Stage"],
  ["assets/images/event_ev_cleantech.jpg", "EV & CleanTech Summit"],
  ["assets/images/event_fintech_saas.jpg", "FinTech & SaaS Atrium"],
  ["assets/images/event_founder_mixer.jpg", "Espresso Pitch Mixer"],
  ["assets/images/event_buildathon.jpg", "Weekend Buildathon"],
  ["assets/images/event_d2c_conclave.jpg", "D2C Brand Conclave"],
  ["assets/images/event_women_in_tech.jpg", "Women in Tech Panel"],
];

let editingEventId = null;

function upsertCatalogEvent(ev) {
  if (!ev || !ev.id) return;
  const idx = state.events.findIndex((x) => x.id === ev.id);
  if (idx >= 0) {
    state.events[idx] = { ...state.events[idx], ...ev };
  } else {
    state.events.push(ev);
  }
  state.events.sort((a, b) => String(a.starts_at || "").localeCompare(String(b.starts_at || "")));
}

async function loadAdminEvents() {
  try {
    const resp = await fetch(`${API_BASE}/admin/events`);
    if (!resp.ok) return;
    const data = await resp.json();
    if (Array.isArray(data.events)) {
      state.events = data.events;
    }
    if (currentTab === "events" || currentTab === "analytics") {
      renderTab(currentTab);
    }
  } catch (_) { }
}

function toLocalDatetimeInput(iso) {
  if (!iso) return "2027-02-20T16:00";
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return "2027-02-20T16:00";
  const pad = (n) => String(n).padStart(2, "0");
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

function eventStatusBadge(st) {
  if (st === "PUBLISHED") return `<span class="badge-green">LIVE</span>`;
  if (st === "CLOSED") return `<span class="badge-amber">CLOSED</span>`;
  if (st === "PAUSED") return `<span class="badge-slate">PAUSED</span>`;
  return `<span class="badge-red">CANCELLED</span>`;
}

function renderEvents() {
  const published = state.events.filter((e) => e.status === "PUBLISHED").length;
  const closedOrCancelled = state.events.filter((e) => e.status === "CLOSED" || e.status === "CANCELLED").length;
  const totalSeats = state.events.reduce((a, e) => a + Number(e.total_seats || 0), 0);
  const availSeats = state.events.reduce((a, e) => a + Number(e.available_seats || 0), 0);
  const totalCheckedIn = state.events.reduce((a, e) => a + Number(e.checked_in_attendees || 0), 0);
  const totalCheckedInRev = state.events.reduce((a, e) => a + Number(e.checked_in_revenue_inr || 0), 0);

  const rows = state.events.length === 0
    ? `<tr><td colspan="7" class="muted sm" style="text-align:center;padding:24px;">Loading live catalog from Core API (:8000)… <button class="btn-ghost" onclick="loadAdminEvents()">Retry</button></td></tr>`
    : state.events
        .map((e) => {
          const total = Math.max(1, Number(e.total_seats || 1));
          const avail = Number(e.available_seats ?? total);
          const booked = Math.max(0, total - avail);
          const pct = Math.min(100, Math.round((booked / total) * 100));
          const isCancelled = e.status === "CANCELLED";
          const nextToggle = e.status === "CLOSED" ? "PUBLISHED" : "CLOSED";
          return `
          <tr>
            <td>
              <strong>${escHtml(e.title)}</strong>
              <div class="muted xs">${escHtml(e.organizer || "SprintX")} · <span class="kyc-chip">${escHtml(e.booking_kind || "EVENT")}</span></div>
            </td>
            <td>
              <div>${escHtml(e.date_line || "—")}</div>
              <div class="muted xs">${escHtml(e.venue || "")} (${escHtml(e.city || "")})</div>
            </td>
            <td><strong>${Number(e.price_inr) === 0 ? "Free" : `₹${escHtml(e.price_inr)}`}</strong></td>
            <td>
              <div><strong>${booked}</strong> / ${total} <span class="muted xs">(${avail} left)</span></div>
              <div class="seat-bar-wrap"><div class="seat-bar-fill ${pct >= 90 ? "full" : ""}" style="width:${pct}%"></div></div>
            </td>
            <td>
              <strong>${escHtml(e.prebooked_seats || 0)}</strong> booked · <strong style="color:#34d399">${escHtml(e.checked_in_attendees || 0)}</strong> attended
              <div class="muted xs">₹${escHtml(e.revenue_inr || 0)} booked · ₹${escHtml(e.checked_in_revenue_inr || 0)} checked-in</div>
            </td>
            <td>${eventStatusBadge(e.status)}</td>
            <td>
              <div class="event-action-row">
                <button class="btn-purple-sm" onclick="openEventEditor('${escHtml(e.id)}')">Edit</button>
                ${!isCancelled ? `<button class="btn-amber" onclick="sendEventReminder('${escHtml(e.id)}')">1h Alert</button>` : ""}
                ${!isCancelled ? `<button class="btn-ghost" onclick="setEventStatus('${escHtml(e.id)}','${nextToggle}')">${e.status === "CLOSED" ? "Reopen" : "Close"}</button>` : ""}
                <button class="btn-ghost" onclick="viewEventTickets('${escHtml(e.id)}')">Tickets</button>
                ${!isCancelled ? `<button class="btn-red" onclick="cancelAdminEventPrompt('${escHtml(e.id)}')">Cancel</button>` : ""}
              </div>
            </td>
          </tr>`;
        })
        .join("");

  return `
    <div class="kpi-grid" style="margin-bottom:14px;">
      <div class="glass-card kpi-card"><div class="kpi-label">Live Events</div><div class="kpi-value">${published}</div><div class="kpi-delta">${state.events.length} total in catalog</div></div>
      <div class="glass-card kpi-card"><div class="kpi-label">Attended (QR Scan)</div><div class="kpi-value">${totalCheckedIn}</div><div class="kpi-delta">₹${totalCheckedInRev} checked-in rev</div></div>
      <div class="glass-card kpi-card"><div class="kpi-label">Open Capacity</div><div class="kpi-value">${availSeats}</div><div class="kpi-delta">of ${totalSeats} total seats</div></div>
      <div class="glass-card kpi-card"><div class="kpi-label">Closed / Cancelled</div><div class="kpi-value">${closedOrCancelled}</div><div class="kpi-delta">Host cancel = 100% refund</div></div>
    </div>
    <div class="glass-card table-card">
      <div style="display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:12px;flex-wrap:wrap;">
        <p class="muted sm">Every create / edit / close / cancel syncs immediately to Mobile &amp; Web apps via WebSocket. BookMyShow policy: User &gt;24h = 50% base refund, ≤24h = ₹0, Host cancel = 100% refund.</p>
        <div style="display:flex;gap:8px;">
          <button class="btn-ghost" onclick="loadAdminEvents()">Refresh</button>
          <button class="btn-primary sm" onclick="openEventEditor(null)">+ Host / Create Event</button>
        </div>
      </div>
      <table>
        <thead><tr><th>Event &amp; Host</th><th>Date, Time &amp; Venue</th><th>Price</th><th>Seats &amp; Slots</th><th>Prebookings</th><th>Status</th><th>Admin Controls</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>`;
}

window.openEventEditor = (eventId) => {
  editingEventId = eventId;
  const ev = eventId ? state.events.find((x) => x.id === eventId) : null;
  const bannerOptions = EVENT_BANNER_PRESETS.map(
    ([val, label]) => `<option value="${val}" ${ev?.banner_asset === val ? "selected" : ""}>${label}</option>`
  ).join("");
  const cityOptions = Object.keys(EVENT_CITY_COORDS)
    .map((c) => `<option value="${c}" ${(ev?.city || "Hyderabad") === c ? "selected" : ""}>${c}</option>`)
    .join("");
  const root = document.getElementById("drawer-root");
  root.innerHTML = `
    <div class="drawer-backdrop" onclick="if(event.target===this) closeEventEditor()">
      <div class="glass-card drawer-panel" style="max-width:560px;">
        <div class="ev-drawer-head">
          <h3>${ev ? "Edit Live Event" : "Host / Create New Event"}</h3>
          <button class="btn-ghost" onclick="closeEventEditor()">✕</button>
        </div>
        <div class="event-form-grid">
          <div class="form-group span-2" style="margin:0"><label>Event Title</label><input id="ev-title" value="${escHtml(ev?.title || "")}" placeholder="AI Builders Night @T-Hub" /></div>
          <div class="form-group" style="margin:0"><label>Start Date &amp; Time</label><input id="ev-start" type="datetime-local" value="${toLocalDatetimeInput(ev?.starts_at)}" /></div>
          <div class="form-group" style="margin:0"><label>End Date &amp; Time</label><input id="ev-end" type="datetime-local" value="${toLocalDatetimeInput(ev?.ends_at || ev?.starts_at)}" /></div>
          <div class="form-group span-2" style="margin:0"><label>Venue Address</label><input id="ev-venue" value="${escHtml(ev?.venue || "")}" placeholder="T-Hub Phase 2 Atrium, Hyderabad" /></div>
          <div class="form-group" style="margin:0"><label>City</label><select id="ev-city">${cityOptions}</select></div>
          <div class="form-group" style="margin:0"><label>Type</label><select id="ev-kind"><option value="EVENT" ${ev?.booking_kind === "COHORT" ? "" : "selected"}>EVENT</option><option value="COHORT" ${ev?.booking_kind === "COHORT" ? "selected" : ""}>COHORT</option></select></div>
          <div class="form-group" style="margin:0"><label>Host / Organizer</label><input id="ev-org" value="${escHtml(ev?.organizer || "SprintX Global")}" /></div>
          <div class="form-group" style="margin:0"><label>Host Badge / Role</label><input id="ev-org-role" value="${escHtml(ev?.organizer_role || "Verified Innovation Hub")}" /></div>
          <div class="form-group" style="margin:0"><label>Ticket Price (₹ · 0 = Free)</label><input id="ev-price" type="number" min="0" value="${escHtml(ev?.price_inr ?? 499)}" /></div>
          <div class="form-group" style="margin:0"><label>Total Seats</label><input id="ev-seats" type="number" min="1" value="${escHtml(ev?.total_seats ?? 120)}" /></div>
          <div class="form-group" style="margin:0"><label>Cover Preset</label><select id="ev-banner">${bannerOptions}</select></div>
          <div class="form-group" style="margin:0"><label>Status</label><select id="ev-status" ${ev?.status === "CANCELLED" ? "disabled" : ""}><option value="PUBLISHED" ${ev?.status === "PUBLISHED" || !ev ? "selected" : ""}>PUBLISHED (Live)</option><option value="CLOSED" ${ev?.status === "CLOSED" ? "selected" : ""}>CLOSED (Sold Out / Stopped)</option><option value="PAUSED" ${ev?.status === "PAUSED" ? "selected" : ""}>PAUSED (Hidden Draft)</option></select></div>
          <div class="form-group span-2" style="margin:0"><label>Custom Cover Image URL (optional, overrides preset)</label><input id="ev-cover-url" value="${escHtml(ev?.custom_cover_url || "")}" placeholder="https://cdn.sprintxapp.com/events/banner.jpg" /></div>
          <div class="form-group span-2" style="margin:0"><label>Tags (comma separated)</label><input id="ev-tags" value="${escHtml((ev?.tags || ["Startup", "Networking"]).join(", "))}" /></div>
          <div class="form-group span-2" style="margin:0"><label>About Event</label><textarea id="ev-about" class="drawer-textarea" placeholder="Agenda, speakers & pitch details...">${escHtml(ev?.about || "")}</textarea></div>
        </div>
        <div class="drawer-actions" style="margin-top:14px;justify-content:flex-end;">
          <button class="btn-ghost" onclick="closeEventEditor()">Cancel</button>
          <button class="btn-primary sm" onclick="saveEventFromEditor()">${ev ? "Save & Sync Live" : "Publish Event Live"}</button>
        </div>
      </div>
    </div>`;
};

window.closeEventEditor = () => {
  editingEventId = null;
  document.getElementById("drawer-root").innerHTML = "";
};

window.saveEventFromEditor = async () => {
  const title = document.getElementById("ev-title")?.value?.trim();
  const venue = document.getElementById("ev-venue")?.value?.trim();
  const city = document.getElementById("ev-city")?.value || "Hyderabad";
  const startRaw = document.getElementById("ev-start")?.value;
  const endRaw = document.getElementById("ev-end")?.value;
  if (!title || !venue || !startRaw) {
    showToast("Title, Venue & Start Date/Time required.");
    return;
  }
  const coords = EVENT_CITY_COORDS[city] || EVENT_CITY_COORDS.Hyderabad;
  const payload = {
    title,
    starts_at: new Date(startRaw).toISOString(),
    ends_at: endRaw ? new Date(endRaw).toISOString() : null,
    venue,
    city,
    latitude: coords.lat,
    longitude: coords.lng,
    organizer: document.getElementById("ev-org")?.value?.trim() || "SprintX Global",
    organizer_role: document.getElementById("ev-org-role")?.value?.trim() || "Verified Ecosystem Host",
    price_inr: Math.max(0, Number(document.getElementById("ev-price")?.value) || 0),
    total_seats: Math.max(1, Number(document.getElementById("ev-seats")?.value) || 100),
    banner_asset: document.getElementById("ev-banner")?.value || "assets/images/event_ai_robotics.jpg",
    custom_cover_url: document.getElementById("ev-cover-url")?.value?.trim() || null,
    tags: (document.getElementById("ev-tags")?.value || "").split(",").map((s) => s.trim()).filter(Boolean),
    booking_kind: document.getElementById("ev-kind")?.value || "EVENT",
    about: document.getElementById("ev-about")?.value?.trim() || "",
    status: document.getElementById("ev-status")?.value || "PUBLISHED",
  };
  try {
    const url = editingEventId
      ? `${API_BASE}/admin/events/${encodeURIComponent(editingEventId)}`
      : `${API_BASE}/admin/events`;
    const method = editingEventId ? "PATCH" : "POST";
    const resp = await fetch(url, {
      method,
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });
    const data = await resp.json();
    if (!resp.ok) { showToast(data.detail || "Save failed"); return; }
    upsertCatalogEvent(data.event);
    closeEventEditor();
    renderTab("events");
    showToast(`✓ Synced "${data.event.title}" live to User App!`);
  } catch (_) {
    showToast("Could not reach Core API (:8000)");
  }
};

window.setEventStatus = async (eventId, nextStatus) => {
  try {
    const resp = await fetch(`${API_BASE}/admin/events/${encodeURIComponent(eventId)}`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ status: nextStatus }),
    });
    const data = await resp.json();
    if (!resp.ok) { showToast(data.detail || "Status update failed"); return; }
    upsertCatalogEvent(data.event);
    renderTab("events");
    showToast(`✓ Event marked ${nextStatus} & synced live!`);
  } catch (_) {
    showToast("Could not reach Core API (:8000)");
  }
};

window.cancelAdminEventPrompt = async (eventId) => {
  const ev = state.events.find((x) => x.id === eventId);
  if (!ev) return;
  const reason = window.prompt(
    `Cancel "${ev.title}"?\nAll active ticket holders automatically receive 100% REFUND.\nEnter reason:`,
    "Schedule change by host. 100% refund initiated."
  );
  if (reason === null) return;
  try {
    const resp = await fetch(`${API_BASE}/admin/events/${encodeURIComponent(eventId)}/cancel`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ reason }),
    });
    const data = await resp.json();
    if (!resp.ok) { showToast(data.detail || "Cancel failed"); return; }
    upsertCatalogEvent(data.event);
    await loadAdminTracking();
    renderTab("events");
    showToast(`✓ Event cancelled · ${data.refunded_tickets || 0} attendee(s) queued for 100% refund!`);
  } catch (_) {
    showToast("Could not reach Core API (:8000)");
  }
};

window.viewEventTickets = (eventId) => {
  currentBookingSubtab = "events";
  renderTab("bookings");
  showToast(`Filtered Bookings → Event Tickets (${eventId})`);
};

window.sendEventReminder = async (eventId) => {
  try {
    const resp = await fetch(`${API_BASE}/admin/events/${encodeURIComponent(eventId)}/send-reminder`, {
      method: "POST",
    });
    const data = await resp.json();
    if (!resp.ok) { showToast(data.detail || "Reminder failed"); return; }
    showToast(`✓ 1-Hour Reminder pushed live for "${data.reminder?.title}"!`);
  } catch (_) {
    showToast("Could not reach Core API (:8000)");
  }
};

function upsertEventTicket(t) {
  if (!t || !t.ticket_code) return;
  const idx = state.eventTickets.findIndex((x) => x.ticket_code === t.ticket_code);
  if (idx >= 0) {
    state.eventTickets[idx] = { ...state.eventTickets[idx], ...t };
  } else {
    state.eventTickets.unshift(t);
  }
}

function upsertMentorBooking(b) {
  if (!b || !b.booking_ref) return;
  const row = {
    id: b.booking_ref,
    user: b.mentee_name || "SprintX User",
    mentor: b.mentor_name,
    slot: `${b.slot_date} · ${b.time_label}`,
    amount: Number(b.amount_inr) || 0,
    feePct: Number(b.fee_pct) || 10,
    status: b.status || "CONFIRMED",
    sync: `<span class="sync-pair">${CHECK_MINI_SVG} Meet · ${CHECK_MINI_SVG} Notion</span>`,
    isDb: true,
  };
  const idx = state.bookings.findIndex((x) => x.id === row.id);
  if (idx >= 0) {
    state.bookings[idx] = row;
  } else {
    state.bookings.unshift(row);
  }
}

async function loadAdminTracking() {
  try {
    const resp = await fetch(`${API_BASE}/admin/tracking`);
    if (!resp.ok) return;
    const data = await resp.json();
    if (data.kpis) state.trackingKpis = data.kpis;
    if (Array.isArray(data.tickets)) {
      [...data.tickets].reverse().forEach((t) => upsertEventTicket(t));
    }
    if (Array.isArray(data.bookings)) {
      [...data.bookings].reverse().forEach((b) => upsertMentorBooking(b));
    }
    if (currentTab === "bookings" || currentTab === "analytics") {
      renderTab(currentTab);
    }
  } catch (_) { }
  try {
    const tr = await fetch(`${API_BASE}/admin/payment-methods/summary`);
    if (tr.ok) {
      state.tokenSummary = await tr.json();
      if (currentTab === "memberships") renderTab("memberships");
    }
  } catch (_) { }
}

function renderBookings() {
  const validTickets = state.eventTickets.filter((t) => t.status === "VALID" || t.status === "CHECKED_IN");
  const subtabBar = `
    <div class="subtab-bar">
      <button class="subtab-btn ${currentBookingSubtab === "mentors" ? "active" : ""}" onclick="setBookingSubtab('mentors')">Mentor Bookings (${state.bookings.length})</button>
      <button class="subtab-btn ${currentBookingSubtab === "events" ? "active" : ""}" onclick="setBookingSubtab('events')">Event Tickets &amp; QR (${state.eventTickets.length})</button>
      <button class="btn-ghost" style="margin-left:auto;" onclick="loadAdminTracking()">Refresh Live DB</button>
    </div>`;

  if (currentBookingSubtab === "events") {
    const rows = state.eventTickets.length === 0
      ? `<tr><td colspan="8" class="muted sm" style="text-align:center;padding:20px;">No Event/Cohort QR tickets recorded yet. Book a Free or Paid pass on Mobile to see live sync here!</td></tr>`
      : state.eventTickets
          .map(
            (t) => `
        <tr>
          <td><strong>${escHtml(t.ticket_code)}</strong><div class="muted xs">${escHtml(t.invoice_number || "—")} · ${escHtml(t.payment_method || "Free RSVP")}</div></td>
          <td><span class="kyc-chip">${escHtml(t.booking_kind || "EVENT")}</span> <strong>${escHtml(t.event_title)}</strong><div class="muted xs">${escHtml(t.attendee_name || "Guest")} · ${escHtml(t.city || "")}</div></td>
          <td>${escHtml(t.qty)}</td>
          <td>${t.promo_code ? `<span class="badge-amber">${escHtml(t.promo_code)}</span>` : "—"}</td>
          <td>₹${escHtml(t.total_inr)}${Number(t.refund_amount_inr || 0) > 0 ? `<div class="muted xs">Refund ₹${escHtml(t.refund_amount_inr)} (${escHtml(t.refund_pct || 0)}%)</div>` : ""}</td>
          <td>${t.invoice_emailed_at ? `<span class="badge-green">EMAILED</span>` : `<span class="badge-amber">PENDING</span>`}</td>
          <td><span class="${t.status === "VALID" || t.status === "CHECKED_IN" ? "badge-green" : (t.status === "CANCELLED" ? "badge-slate" : "badge-amber")}">${escHtml(t.status)}${t.cancelled_by ? ` · ${escHtml(t.cancelled_by)}` : ""}</span></td>
          <td>
            ${t.status === "VALID" ? `<button class="btn-green" onclick="checkInEventTicket('${escHtml(t.ticket_code)}')">Check-In</button> <button class="btn-red" onclick="cancelEventTicket('${escHtml(t.ticket_code)}')">Cancel (Policy)</button>` : "—"}
          </td>
        </tr>`
          )
          .join("");
    return `${subtabBar}
      <div class="glass-card table-card">
        <p class="muted sm" style="margin-bottom:10px;">Active valid passes: <strong>${validTickets.reduce((a, x) => a + Number(x.qty || 1), 0)} seat(s)</strong> · One-Time Payments Only (Zero AutoPay). Invoice emails logged in Approvals → Email Outbox.</p>
        <table>
          <thead><tr><th>QR / Invoice</th><th>Event / Cohort &amp; Attendee</th><th>Qty</th><th>Promo</th><th>INR</th><th>Mail</th><th>Status</th><th>Action</th></tr></thead>
          <tbody>${rows}</tbody>
        </table>
      </div>`;
  }

  const rows = state.bookings
    .map(
      (b) => `
      <tr>
        <td><strong>${escHtml(b.user)}</strong><div class="muted xs">${escHtml(b.id)}</div></td>
        <td>${escHtml(b.mentor)}</td>
        <td>${escHtml(b.slot)}</td>
        <td>₹${escHtml(b.amount)} <span class="muted xs">(${escHtml(b.feePct)}%)</span></td>
        <td>${b.sync}</td>
        <td><span class="${b.status === "CONFIRMED" ? "badge-green" : "badge-amber"}">${escHtml(b.status)}</span></td>
        <td>${b.status === "CONFIRMED" ? `<button class="btn-red" onclick="refundBooking('${escHtml(b.id)}')">Issue Refund</button>` : "—"}</td>
      </tr>`
    )
    .join("");
  return `${subtabBar}<div class="glass-card table-card"><table><thead><tr><th>User</th><th>Mentor</th><th>Slot</th><th>INR</th><th>Sync</th><th>Status</th><th>Action</th></tr></thead><tbody>${rows}</tbody></table></div>`;
}

window.setBookingSubtab = (sub) => {
  currentBookingSubtab = sub;
  renderTab("bookings");
};
window.loadAdminTracking = loadAdminTracking;
window.checkInEventTicket = async (code) => {
  try {
    const resp = await fetch(`${API_BASE}/admin/tickets/${encodeURIComponent(code)}/check-in`, { method: "POST" });
    const data = await resp.json();
    if (!resp.ok) { showToast(data.detail || "Check-in failed"); return; }
    upsertEventTicket(data.ticket);
    renderTab("bookings");
    showToast(`✓ Checked in ${code}`);
  } catch (_) { showToast("Could not reach Core API (:8000)"); }
};
window.cancelEventTicket = async (code) => {
  try {
    const resp = await fetch(`${API_BASE}/events/tickets/${encodeURIComponent(code)}/cancel`, { method: "POST" });
    const data = await resp.json();
    if (!resp.ok) { showToast(data.detail || "Cancel failed"); return; }
    upsertEventTicket(data.ticket);
    renderTab("bookings");
    showToast(data.policy_note || `✓ Updated ${code} → ${data.ticket?.status}`);
    await loadAdminEvents();
  } catch (_) { showToast("Could not reach Core API (:8000)"); }
};

function renderOffers() {
  const list = state.offers.filter((o) => o.scope === currentOfferScope);
  const rows = list.map((o) => `
    <tr>
      <td><strong>${o.title}</strong></td>
      <td><span class="badge-amber">${o.code}</span></td>
      <td>${o.kind === "PERCENT" ? `${o.value}% OFF` : `₹${o.value} OFF`}</td>
      <td><span class="${o.active ? "badge-green" : "badge-red"}">${o.active ? "ACTIVE" : "PAUSED"}</span></td>
      <td>
        <button class="btn-ghost" onclick="toggleOffer('${o.id}')">${o.active ? "Pause" : "Activate"}</button>
      </td>
    </tr>`).join("");
  return `
    <div class="subtab-bar">
      <button class="subtab-btn ${currentOfferScope === "MEMBERSHIP" ? "active" : ""}" onclick="setOfferScope('MEMBERSHIP')">Membership Offers (Admin Control)</button>
      <button class="subtab-btn ${currentOfferScope === "MENTORS_EVENTS_OTHER" ? "active" : ""}" onclick="setOfferScope('MENTORS_EVENTS_OTHER')">Mentors, Events &amp; Others</button>
    </div>
    <div class="glass-card table-card" style="margin-bottom:14px;">
      <div class="offer-form-grid">
        <div class="form-group" style="margin:0"><label>Offer Title</label><input id="of-title" placeholder="Festive Discount" /></div>
        <div class="form-group" style="margin:0"><label>Promo Code</label><input id="of-code" placeholder="SANKRANTI20" /></div>
        <div class="form-group" style="margin:0"><label>Type</label><select id="of-kind"><option value="PERCENT">Percent (%)</option><option value="FLAT_INR">Flat (₹)</option></select></div>
        <div class="form-group" style="margin:0"><label>Value</label><input id="of-val" type="number" value="20" /></div>
        <button class="btn-primary sm" onclick="addOffer()">+ Add Offer</button>
      </div>
    </div>
    <div class="glass-card table-card">
      <table>
        <thead><tr><th>Title</th><th>Code</th><th>Discount</th><th>Status</th><th>Action</th></tr></thead>
        <tbody>${rows || '<tr><td colspan="5" class="muted">No offers in this variation yet.</td></tr>'}</tbody>
      </table>
    </div>`;
}

function renderModeration() {
  const userRows = state.moderationUsers.map((u) => `
    <tr>
      <td><strong>${u.name}</strong><div class="muted xs">${u.email}</div></td>
      <td>${u.reportRef}</td>
      <td class="muted sm">${u.reason}</td>
      <td><span class="${u.status === "ACTIVE" ? "badge-green" : "badge-red"}">${u.status}</span></td>
      <td>
        <div class="mod-actions">
          <button class="btn-ghost" onclick="moderateUser('${u.id}','SUSPENDED')">Suspend 30d</button>
          <button class="btn-red" onclick="moderateUser('${u.id}','REMOVED')">Force Remove</button>
          <button class="btn-red" onclick="moderateUser('${u.id}','DELETED')">Delete</button>
          ${u.status !== "ACTIVE" ? `<button class="btn-green" onclick="moderateUser('${u.id}','ACTIVE')">Restore</button>` : ""}
        </div>
      </td>
    </tr>`).join("");

  const snapRows = state.archivedSnapshots.map((s) => `
    <tr>
      <td><strong>${s.name}</strong> (${s.email})</td>
      <td><span class="badge-amber">${s.action}</span></td>
      <td class="muted xs">${s.reason}</td>
      <td class="muted xs">Retained 90 days (until ${s.retentionUntil})</td>
    </tr>`).join("");

  return `
    <div class="glass-card table-card" style="margin-bottom:16px;">
      <p class="muted sm" style="margin-bottom:12px;">Force removal, suspension, or deletion immediately revokes access and secretly archives the last state snapshot for 90 days (admin-only DB audit).</p>
      <table>
        <thead><tr><th>User</th><th>Report Ref</th><th>Reason</th><th>Status</th><th>Enforcement Actions</th></tr></thead>
        <tbody>${userRows}</tbody>
      </table>
    </div>
    <div class="glass-card table-card">
      <h3 style="margin-bottom:10px;font-size:14.5px;">Hidden 90-Day Snapshot Archive (Internal Audit)</h3>
      <table>
        <thead><tr><th>User</th><th>Action</th><th>Reason</th><th>Retention</th></tr></thead>
        <tbody>${snapRows || '<tr><td colspan="4" class="muted sm">No archived snapshots recorded yet.</td></tr>'}</tbody>
      </table>
    </div>`;
}

function renderSettings() {
  const s = state.settings;
  const isLight = document.body.classList.contains("light-mode");
  const subtabs = `
    <div class="subtab-bar">
      <button class="subtab-btn ${currentSettingsSubtab === "appearance" ? "active" : ""}" onclick="setSettingsSubtab('appearance')">Appearance</button>
      <button class="subtab-btn ${currentSettingsSubtab === "rules" ? "active" : ""}" onclick="setSettingsSubtab('rules')">Platform Rules</button>
      <button class="subtab-btn ${currentSettingsSubtab === "privacy_policy" ? "active" : ""}" onclick="setSettingsSubtab('privacy_policy')">Privacy Policy</button>
      <button class="subtab-btn ${currentSettingsSubtab === "terms_conditions" ? "active" : ""}" onclick="setSettingsSubtab('terms_conditions')">Terms &amp; Conditions</button>
      <button class="subtab-btn ${currentSettingsSubtab === "safety_abuse_policy" ? "active" : ""}" onclick="setSettingsSubtab('safety_abuse_policy')">Safety Policy</button>
    </div>`;

  if (currentSettingsSubtab === "appearance") {
    return `${subtabs}
      <div class="glass-card table-card" style="max-width:460px;">
        <div class="theme-toggle-card">
          <div>
            <strong style="font-size:14.5px;">Light Mode</strong>
            <div class="muted xs" style="margin-top:2px;">Toggle dark / light appearance</div>
          </div>
          <label class="ios-switch" aria-label="Toggle light mode">
            <input type="checkbox" ${isLight ? "checked" : ""} onchange="toggleAdminTheme()" />
            <span class="ios-slider"></span>
          </label>
        </div>
      </div>`;
  }
  if (currentSettingsSubtab === "rules") {
    return `${subtabs}
      <div class="glass-card table-card" style="max-width:560px;">
        <div class="form-group"><label>Max Bookings per User / Day</label><input id="set-cap" type="number" value="${s.pilot_max_bookings_per_user_day}" /></div>
        <div class="form-group"><label>Top Mentor Commission (%)</label><input id="set-top" type="number" value="${s.mentor_commission_top_percent}" /></div>
        <div class="form-group"><label>Standard Mentor Commission (%)</label><input id="set-std" type="number" value="${s.mentor_commission_standard_percent}" /></div>
        <div class="form-group"><label>Full Refund Window (Hours before slot)</label><input id="set-ref" type="number" value="${s.mentor_cancel_refund_hours}" /></div>
        <button class="btn-primary" onclick="saveSettings()">Save &amp; Sync Rules</button>
      </div>`;
  }
  const pol = state.policies[currentSettingsSubtab];
  return `${subtabs}
    <div class="glass-card table-card" style="max-width:680px;">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px;">
        <h3>${pol.title}</h3>
        <span class="badge-amber">v${pol.version}</span>
      </div>
      <textarea id="policy-content" class="policy-area">${pol.content}</textarea>
      <button class="btn-primary" onclick="savePolicy('${currentSettingsSubtab}')">Save Policy &amp; Sync</button>
    </div>`;
}

function renderMemberships() {
  const activeSubs = state.membershipPlans.reduce((sum, p) => sum + (p.code === "free" ? 0 : p.subscribers), 0);
  const mrr = state.membershipPlans.reduce((sum, p) => sum + p.monthly * p.subscribers, 0);
  const rows = state.membershipPlans
    .map(
      (p) => `
      <tr>
        <td><strong>${p.name}</strong><div class="muted xs">${p.tagline}</div></td>
        <td><input class="inline-input" type="number" id="mp-mo-${p.id}" value="${p.monthly}" /></td>
        <td><input class="inline-input" type="number" id="mp-yr-${p.id}" value="${p.yearly}" /></td>
        <td><input class="inline-input" type="number" id="mp-disc-${p.id}" value="${p.mentorDiscountPct}" style="width:68px;" /> %</td>
        <td><span class="${p.active ? "badge-green" : "badge-amber"}">${p.active ? "LIVE" : "PAUSED"}</span></td>
        <td><strong>${p.subscribers}</strong></td>
        <td>
          <button class="btn-green" onclick="saveMembershipPlan('${p.id}')">Save &amp; Sync</button>
          <button class="btn-ghost" onclick="toggleMembershipPlan('${p.id}')">${p.active ? "Pause" : "Enable"}</button>
        </td>
      </tr>`
    )
    .join("");
  return `
    <div class="kpi-grid" style="grid-template-columns:repeat(4,minmax(0,1fr));margin-bottom:16px;">
      <div class="glass-card kpi-card"><div class="kpi-label">Active Paid Subs</div><div class="kpi-value">${activeSubs}</div><div class="kpi-delta">Pro + Scale tiers</div></div>
      <div class="glass-card kpi-card"><div class="kpi-label">Estimated MRR</div><div class="kpi-value">₹${mrr.toLocaleString("en-IN")}</div><div class="kpi-delta">INR monthly run rate</div></div>
      <div class="glass-card kpi-card"><div class="kpi-label">Promo Scope</div><div class="kpi-value">MEMBERSHIP</div><div class="kpi-delta">Managed in Discounts &amp; Offers</div></div>
      <div class="glass-card kpi-card"><div class="kpi-label">RBI Token Vault</div><div class="kpi-value">${state.tokenSummary?.active_tokens ?? 0}</div><div class="kpi-delta">${state.tokenSummary?.revoked_tokens ?? 0} revoked · Zero PAN</div></div>
    </div>
    <div class="glass-card table-card">
      <p class="muted sm" style="margin-bottom:12px;">All prices are in INR (₹). Saving instantly broadcasts <code>membership.plans_updated</code> to mobile &amp; web apps.</p>
      <table>
        <thead><tr><th>Plan</th><th>Monthly (₹)</th><th>Yearly (₹)</th><th>Mentor Fee Off</th><th>Status</th><th>Users</th><th>Actions</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>`;
}

const tabMeta = {
  analytics: ["Analytics & Trends", "Real-time overview across SprintX ecosystem", renderAnalytics],
  approvals: ["Approvals & Sign-ins", "Review pending founders, investors & mentor applications", renderApprovals],
  mentors: ["Mentors & Rates", "Verify badges, toggle 15%/10% commission & edit INR rates", renderMentors],
  investors: ["Investors", "Verify investor profiles shown in the mobile app", renderInvestors],
  hubs: ["Hubs & Accelerators", "Manage T-Hub, accelerators & map locations", renderHubs],
  events: ["Events", "Publish SprintX events, tickets & seating caps", renderEvents],
  bookings: ["Bookings & Refunds", "Monitor Meet/Notion sync & issue 24h policy refunds", renderBookings],
  memberships: ["Memberships & Plans", "Manage Free, Pro & Scale INR pricing, perks & MRR", renderMemberships],
  offers: ["Discounts & Offers", "Manage Membership offers & combined Mentor/Event promos", renderOffers],
  moderation: ["Moderation", "Suspend, force remove, or delete abusive accounts (90-day hidden archive)", renderModeration],
  settings: ["Settings", "Appearance, platform rules, privacy, terms & safety policies", renderSettings],
};

function renderTab(tab) {
  currentTab = tab;
  document.querySelectorAll(".nav-item").forEach((b) => {
    b.classList.toggle("active", b.dataset.tab === tab);
  });
  const [title, sub, fn] = tabMeta[tab];
  document.getElementById("page-title").textContent = title;
  document.getElementById("page-subtitle").textContent = sub;
  document.getElementById("tab-content").innerHTML = fn();
}

window.updateApproval = (id, status) => {
  const item = state.approvals.find((a) => a.id === id);
  if (!item) return;
  item.status = status;
  updateApprovalsBadge();
  renderTab(currentTab);
  pushLiveBroadcast("approval.updated", { id: item.id, name: item.name, status }, `${item.name} → ${status}`);
};
window.saveMentor = (id) => {
  const m = state.mentors.find((x) => x.id === id);
  if (!m) return;
  m.hourly = Number(document.getElementById(`hr-${id}`).value) || m.hourly;
  m.daily = Number(document.getElementById(`dy-${id}`).value) || m.daily;
  renderTab(currentTab);
  pushLiveBroadcast(
    "mentor.updated",
    { id: m.id, hourly: m.hourly, daily: m.daily, top: m.top, verified: m.verified },
    `${m.name}: ₹${m.hourly}/hr · ₹${m.daily}/day`
  );
};
window.toggleMentorTop = (id) => {
  const m = state.mentors.find((x) => x.id === id);
  if (!m) return;
  m.top = !m.top;
  renderTab(currentTab);
  pushLiveBroadcast(
    "mentor.updated",
    { id: m.id, hourly: m.hourly, daily: m.daily, top: m.top, verified: m.verified },
    `${m.name} commission → ${m.top ? "15%" : "10%"}`
  );
};
window.toggleInvestor = (id) => {
  const inv = state.investors.find((x) => x.id === id);
  if (!inv) return;
  inv.verified = !inv.verified;
  renderTab(currentTab);
  pushLiveBroadcast("investor.updated", { id: inv.id, verified: inv.verified }, `${inv.name} verified → ${inv.verified}`);
};
window.refundBooking = async (id) => {
  const b = state.bookings.find((x) => x.id === id);
  if (!b) return;
  if (b.isDb) {
    try {
      await fetch(`${API_BASE}/mentors/bookings/sync/${encodeURIComponent(id)}/cancel`, { method: "POST" });
    } catch (_) { }
  }
  b.status = "REFUNDED";
  renderTab(currentTab);
  pushLiveBroadcast("booking.refunded", { booking_id: b.id }, `Refund initiated for ${b.user}`);
};
window.saveSettings = () => {
  state.settings.pilot_max_bookings_per_user_day = Number(document.getElementById("set-cap").value) || 3;
  state.settings.mentor_commission_top_percent = Number(document.getElementById("set-top").value) || 15;
  state.settings.mentor_commission_standard_percent = Number(document.getElementById("set-std").value) || 10;
  state.settings.mentor_cancel_refund_hours = Number(document.getElementById("set-ref").value) || 24;
  pushLiveBroadcast("settings.updated", state.settings, "Pilot & Commission settings updated");
};

document.getElementById("login-btn").addEventListener("click", () => {
  const email = document.getElementById("admin-email").value.trim();
  const pass = document.getElementById("admin-pass").value;
  if (email === "admin@sprintxapp.com" && pass === "sprintx-admin") {
    document.getElementById("login-view").classList.add("hidden");
    document.getElementById("portal-view").classList.remove("hidden");
    renderTab("analytics");
    updateApprovalsBadge();
    loadAdminApplications();
    loadAdminEvents();
    loadAdminTracking();
    connectWebSocket();
  } else {
    document.getElementById("login-error").classList.remove("hidden");
  }
});

document.getElementById("logout-btn").addEventListener("click", () => {
  document.getElementById("portal-view").classList.add("hidden");
  document.getElementById("login-view").classList.remove("hidden");
});

document.getElementById("quick-broadcast-btn").addEventListener("click", () => {
  pushLiveBroadcast("announcement", { message: "Live update pushed from SprintX Admin Portal!" }, "Manual live refresh");
});

document.querySelectorAll(".nav-item[data-tab]").forEach((btn) => {
  btn.addEventListener("click", () => renderTab(btn.dataset.tab));
});

// Toggle expanded sidebar <-> compact icon rail
const sidebarToggle = document.getElementById("sidebar-toggle");
const portalShell = document.getElementById("portal-view");
if (sidebarToggle && portalShell) {
  sidebarToggle.addEventListener("click", () => portalShell.classList.toggle("collapsed"));
  document.querySelector(".sidebar-brand")?.addEventListener("click", () => {
    if (portalShell.classList.contains("collapsed")) portalShell.classList.remove("collapsed");
  });
}

// Persistent Dark / Light mode (controlled inside Settings -> Appearance)
function applyTheme(mode) {
  document.body.classList.toggle("light-mode", mode === "light");
  localStorage.setItem("sprintx_admin_theme", mode);
}
applyTheme(localStorage.getItem("sprintx_admin_theme") || "dark");

window.toggleAdminTheme = () => {
  const next = document.body.classList.contains("light-mode") ? "dark" : "light";
  applyTheme(next);
  renderTab("settings");
};
window.setSettingsSubtab = (sub) => {
  currentSettingsSubtab = sub;
  renderTab("settings");
};
window.savePolicy = (key) => {
  const val = document.getElementById("policy-content")?.value?.trim();
  if (!val) return;
  state.policies[key].content = val;
  pushLiveBroadcast("policy.updated", { key, version: state.policies[key].version }, `${state.policies[key].title} saved`);
};
window.setOfferScope = (scope) => {
  currentOfferScope = scope;
  renderTab("offers");
};
window.addOffer = () => {
  const title = document.getElementById("of-title")?.value?.trim();
  const code = document.getElementById("of-code")?.value?.trim().toUpperCase();
  const kind = document.getElementById("of-kind")?.value || "PERCENT";
  const value = Number(document.getElementById("of-val")?.value) || 0;
  if (!title || !code) return showToast("Enter Offer Title & Promo Code");
  state.offers.unshift({ id: `of_${Date.now()}`, title, code, scope: currentOfferScope, kind, value, active: true });
  renderTab("offers");
  pushLiveBroadcast("offer.updated", { code, scope: currentOfferScope, kind, value, active: true }, `Offer ${code} added`);
};
window.toggleOffer = (id) => {
  const o = state.offers.find((x) => x.id === id);
  if (!o) return;
  o.active = !o.active;
  renderTab("offers");
  pushLiveBroadcast("offer.updated", { code: o.code, active: o.active }, `${o.code} → ${o.active ? "ACTIVE" : "PAUSED"}`);
};
window.saveMembershipPlan = (id) => {
  const p = state.membershipPlans.find((x) => x.id === id);
  if (!p) return;
  p.monthly = Math.max(0, Number(document.getElementById(`mp-mo-${id}`).value) || 0);
  p.yearly = Math.max(0, Number(document.getElementById(`mp-yr-${id}`).value) || 0);
  p.mentorDiscountPct = Math.min(100, Math.max(0, Number(document.getElementById(`mp-disc-${id}`).value) || 0));
  renderTab("memberships");
  pushLiveBroadcast(
    "membership.plans_updated",
    {
      code: p.code,
      name: p.name,
      price_monthly_inr: p.monthly,
      price_yearly_inr: p.yearly,
      mentor_fee_discount_pct: p.mentorDiscountPct,
      is_active: p.active,
    },
    `${p.name} updated → ₹${p.monthly}/mo · ₹${p.yearly}/yr`
  );
};
window.toggleMembershipPlan = (id) => {
  const p = state.membershipPlans.find((x) => x.id === id);
  if (!p) return;
  p.active = !p.active;
  renderTab("memberships");
  pushLiveBroadcast(
    "membership.plans_updated",
    { code: p.code, is_active: p.active },
    `${p.name} → ${p.active ? "LIVE" : "PAUSED"}`
  );
};
window.moderateUser = (id, action) => {
  const u = state.moderationUsers.find((x) => x.id === id);
  if (!u) return;
  u.status = action;
  const until = new Date(Date.now() + 90 * 86400000).toISOString().slice(0, 10);
  state.archivedSnapshots.unshift({ name: u.name, email: u.email, action, reason: u.reason, retentionUntil: until });
  renderTab("moderation");
  pushLiveBroadcast("user.moderated", { user_id: u.id, action, retention_days: 90 }, `${u.name} → ${action} (90d archive saved)`);
};
