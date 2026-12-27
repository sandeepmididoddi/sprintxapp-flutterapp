// SprintX Isolated Admin Portal — Live WebSocket Sync to Android / iOS / Web
const API_BASE = "http://127.0.0.1:8000/api/v1";
const WS_URL = "ws://127.0.0.1:8000/api/v1/admin/ws/live";

let ws = null;
let currentTab = "analytics";
let currentSettingsSubtab = "appearance";
let currentOfferScope = "MEMBERSHIP";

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
  events: [
    { id: "e1", title: "SprintX Founder Demo Day", city: "Hyderabad", price: 499, seats: 120, status: "PUBLISHED" },
    { id: "e2", title: "4i Pitch Deck Clinic", city: "Online · Meet", price: 0, seats: 250, status: "PUBLISHED" },
  ],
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
        if (msg.type === "connected" && msg.payload?.settings) {
          state.settings = { ...state.settings, ...msg.payload.settings };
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
  const revenue = state.bookings
    .filter((b) => b.status === "CONFIRMED")
    .reduce((acc, b) => acc + b.amount, 0);
  const pendingCount = state.approvals.filter((a) => a.status === "PENDING").length;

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
        <div class="kpi-delta">Sign-ins & applications</div>
      </div>
      <div class="glass-card kpi-card">
        <div class="kpi-label">Confirmed Revenue (INR)</div>
        <div class="kpi-value">₹${revenue.toLocaleString("en-IN")}</div>
        <div class="kpi-delta">Pilot fixed infra: ₹0</div>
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

function renderApprovals() {
  const rows = state.approvals
    .map(
      (a) => `
      <tr>
        <td><strong>${a.name}</strong></td>
        <td>${a.role}</td>
        <td>${a.city}</td>
        <td><span class="${a.status === "APPROVED" ? "badge-green" : "badge-amber"}">${a.status}</span></td>
        <td>
          <button class="btn-green" onclick="updateApproval('${a.id}','APPROVED')">Approve</button>
          <button class="btn-red" onclick="updateApproval('${a.id}','REJECTED')">Reject</button>
        </td>
      </tr>`
    )
    .join("");
  return `
    <div class="glass-card table-card">
      <table>
        <thead><tr><th>Applicant</th><th>Requested Role</th><th>City</th><th>Status</th><th>Action</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>`;
}

function renderMentors() {
  const rows = state.mentors
    .map(
      (m) => `
      <tr>
        <td><strong>${m.name}</strong><div class="muted xs">${m.role}</div></td>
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

function renderEvents() {
  const rows = state.events
    .map(
      (e) => `<tr><td><strong>${e.title}</strong></td><td>${e.city}</td><td>₹${e.price}</td><td>${e.seats}</td><td><span class="badge-green">${e.status}</span></td></tr>`
    )
    .join("");
  return `<div class="glass-card table-card"><table><thead><tr><th>Event</th><th>Venue</th><th>Ticket (₹)</th><th>Seats</th><th>Status</th></tr></thead><tbody>${rows}</tbody></table></div>`;
}

function renderBookings() {
  const rows = state.bookings
    .map(
      (b) => `
      <tr>
        <td><strong>${b.user}</strong></td>
        <td>${b.mentor}</td>
        <td>${b.slot}</td>
        <td>₹${b.amount} <span class="muted xs">(${b.feePct}%)</span></td>
        <td>${b.sync}</td>
        <td><span class="${b.status === "CONFIRMED" ? "badge-green" : "badge-amber"}">${b.status}</span></td>
        <td><button class="btn-red" onclick="refundBooking('${b.id}')">Issue Refund</button></td>
      </tr>`
    )
    .join("");
  return `<div class="glass-card table-card"><table><thead><tr><th>User</th><th>Mentor</th><th>Slot</th><th>INR</th><th>Sync</th><th>Status</th><th>Action</th></tr></thead><tbody>${rows}</tbody></table></div>`;
}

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
    <div class="kpi-grid" style="grid-template-columns:repeat(3,minmax(0,1fr));margin-bottom:16px;">
      <div class="glass-card kpi-card"><div class="kpi-label">Active Paid Subs</div><div class="kpi-value">${activeSubs}</div><div class="kpi-delta">Pro + Scale tiers</div></div>
      <div class="glass-card kpi-card"><div class="kpi-label">Estimated MRR</div><div class="kpi-value">₹${mrr.toLocaleString("en-IN")}</div><div class="kpi-delta">INR monthly run rate</div></div>
      <div class="glass-card kpi-card"><div class="kpi-label">Promo Scope</div><div class="kpi-value">MEMBERSHIP</div><div class="kpi-delta">Managed in Discounts &amp; Offers</div></div>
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
window.refundBooking = (id) => {
  const b = state.bookings.find((x) => x.id === id);
  if (!b) return;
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
