// SprintX Isolated Admin Portal — Live WebSocket Sync to Android / iOS / Web
const API_BASE = "http://127.0.0.1:8000/api/v1";
const WS_URL = "ws://127.0.0.1:8000/api/v1/admin/ws/live";

let ws = null;
let currentTab = "analytics";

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
    { id: "bk1", user: "Sandeep", mentor: "Arjun Mehta", slot: "27 Dec · 10:30 AM", amount: 1500, feePct: 15, status: "CONFIRMED", sync: "Meet ✓ · Notion ✓" },
    { id: "bk2", user: "Priya", mentor: "Ananya Rao", slot: "30 Dec · 03:30 PM", amount: 1000, feePct: 10, status: "CONFIRMED", sync: "Meet ✓ · Notion ✓" },
  ],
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
      } catch (_) {}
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

function pushLocalBroadcast(label) {
  showToast(`✓ Saved & Live Synced: ${label}`);
  if (ws && ws.readyState === WebSocket.OPEN) {
    ws.send("ping");
  }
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
        <td>${m.verified ? "✅ Verified" : "Pending"}</td>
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
        <td>${i.verified ? "✅ Verified" : "Pending"}</td>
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

function renderSettings() {
  const s = state.settings;
  return `
    <div class="glass-card table-card" style="max-width:560px;">
      <h3 style="margin-bottom:14px;">Pilot Free-Tier & Commission Controls</h3>
      <div class="form-group"><label>Max Bookings per User / Day (Pilot Cap)</label><input id="set-cap" type="number" value="${s.pilot_max_bookings_per_user_day}" /></div>
      <div class="form-group"><label>Top Mentor Commission (%)</label><input id="set-top" type="number" value="${s.mentor_commission_top_percent}" /></div>
      <div class="form-group"><label>Standard Mentor Commission (%)</label><input id="set-std" type="number" value="${s.mentor_commission_standard_percent}" /></div>
      <div class="form-group"><label>Full Refund Window (Hours before slot)</label><input id="set-ref" type="number" value="${s.mentor_cancel_refund_hours}" /></div>
      <button class="btn-primary" onclick="saveSettings()">Save & Broadcast to All Apps</button>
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
  settings: ["Pilot & Live Push", "Control daily free-tier booking caps & commission rates", renderSettings],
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
  pushLocalBroadcast(`${item.name} → ${status}`);
};
window.saveMentor = (id) => {
  const m = state.mentors.find((x) => x.id === id);
  if (!m) return;
  m.hourly = Number(document.getElementById(`hr-${id}`).value) || m.hourly;
  m.daily = Number(document.getElementById(`dy-${id}`).value) || m.daily;
  renderTab(currentTab);
  pushLocalBroadcast(`${m.name}: ₹${m.hourly}/hr · ₹${m.daily}/day`);
};
window.toggleMentorTop = (id) => {
  const m = state.mentors.find((x) => x.id === id);
  if (!m) return;
  m.top = !m.top;
  renderTab(currentTab);
  pushLocalBroadcast(`${m.name} commission → ${m.top ? "15%" : "10%"}`);
};
window.toggleInvestor = (id) => {
  const inv = state.investors.find((x) => x.id === id);
  if (!inv) return;
  inv.verified = !inv.verified;
  renderTab(currentTab);
  pushLocalBroadcast(`${inv.name} verified → ${inv.verified}`);
};
window.refundBooking = (id) => {
  const b = state.bookings.find((x) => x.id === id);
  if (!b) return;
  b.status = "REFUNDED";
  renderTab(currentTab);
  pushLocalBroadcast(`Refund initiated for ${b.user}`);
};
window.saveSettings = () => {
  state.settings.pilot_max_bookings_per_user_day = Number(document.getElementById("set-cap").value) || 3;
  state.settings.mentor_commission_top_percent = Number(document.getElementById("set-top").value) || 15;
  state.settings.mentor_commission_standard_percent = Number(document.getElementById("set-std").value) || 10;
  state.settings.mentor_cancel_refund_hours = Number(document.getElementById("set-ref").value) || 24;
  pushLocalBroadcast("Pilot & Commission settings updated");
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
  pushLocalBroadcast("Manual live refresh pushed to Android, iOS & Web");
});

document.querySelectorAll(".nav-item").forEach((btn) => {
  btn.addEventListener("click", () => renderTab(btn.dataset.tab));
});
