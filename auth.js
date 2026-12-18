/* MAISON authentication — Supabase Auth */
(() => {
  const PROJECT_URL = "https://wfnlxqzvlwctkvjntxzn.supabase.co";
  const KEY_STORAGE = "maison_supabase_anon_key";
  let client = null;

  const style = document.createElement("style");
  style.textContent = `
    .auth-screen{position:fixed;inset:0;z-index:50;background:#17251f;display:grid;place-items:center;padding:22px;font-family:'DM Sans',sans-serif}
    .auth-card{width:min(430px,100%);background:#fff;border-radius:12px;padding:34px;box-shadow:0 20px 80px #0005}
    .auth-brand{display:flex;align-items:center;gap:12px;margin-bottom:28px;color:#1d2c25}
    .auth-mark{width:42px;height:42px;border:1px solid #b99a65;border-radius:50%;display:grid;place-items:center;font:28px 'Playfair Display';color:#9d8051}
    .auth-brand b{letter-spacing:3px;font-size:14px;display:block}.auth-brand small{font-size:9px;letter-spacing:1.5px;color:#829087}
    .auth-card h2{font:27px 'Playfair Display';margin:0 0 8px;color:#1d2c25}
    .auth-card p{font-size:12px;color:#829087;line-height:1.6;margin:0 0 22px}
    .auth-card label{display:block;font-size:10px;letter-spacing:1px;color:#637168;margin:14px 0 6px}
    .auth-card input{width:100%;border:1px solid #e2e6e0;border-radius:6px;padding:12px;font:13px 'DM Sans';outline-color:#294b3b}
    .auth-submit{width:100%;margin-top:20px;border:0;border-radius:6px;background:#294b3b;color:#fff;padding:13px;font-weight:600;cursor:pointer}
    .auth-message{font-size:11px;color:#9a5a43;margin-top:13px;min-height:16px}.auth-foot{font-size:10px;color:#98a199;text-align:center;margin-top:22px}
    .auth-hidden{display:none!important}
  `;
  document.head.appendChild(style);

  const overlay = document.createElement("div");
  overlay.className = "auth-screen";
  overlay.innerHTML = `
    <div class="auth-card">
      <div class="auth-brand"><span class="auth-mark">M</span><span><b>MAISON</b><small>HOSPITALITY GROUP</small></span></div>
      <h2 id="auth-title">Welcome back.</h2>
      <p id="auth-description">Sign in to access your hospitality workspace.</p>
      <form id="maison-login">
        <label for="maison-email">EMAIL ADDRESS</label>
        <input id="maison-email" type="email" autocomplete="username" required placeholder="you@example.com">
        <label for="maison-password">PASSWORD</label>
        <input id="maison-password" type="password" autocomplete="current-password" required placeholder="Your password">
        <button class="auth-submit" id="auth-button" type="submit">SIGN IN</button>
      </form>
      <div class="auth-message" id="auth-message" role="status"></div>
      <div class="auth-foot">SECURE ACCESS · MAISON LUANG PRABANG</div>
    </div>`;
  document.body.appendChild(overlay);

  const message = (value, ok=false) => {
    const el = document.getElementById("auth-message");
    el.textContent = value;
    el.style.color = ok ? "#54715d" : "#9a5a43";
  };

  function setBusy(busy) {
    const button = document.getElementById("auth-button");
    button.disabled = busy;
    button.textContent = busy ? "PLEASE WAIT…" : "SIGN IN";
  }

  async function start() {
    const key = localStorage.getItem(KEY_STORAGE);
    if (!key) {
      document.getElementById("auth-title").textContent = "Connect your workspace.";
      document.getElementById("auth-description").textContent =
        "Add your Supabase publishable (anon) key once on this device to activate secure sign-in.";
      const form = document.getElementById("maison-login");
      form.innerHTML = `
        <label for="maison-key">SUPABASE PUBLISHABLE / ANON KEY</label>
        <input id="maison-key" type="password" autocomplete="off" required placeholder="sb_publishable_… or legacy anon key">
        <button class="auth-submit" type="submit">CONNECT SUPABASE</button>`;
      form.addEventListener("submit", async e => {
        e.preventDefault();
        const value = document.getElementById("maison-key").value.trim();
        if (!value) return;
        localStorage.setItem(KEY_STORAGE, value);
        location.reload();
      }, { once:true });
      return;
    }

    if (!window.supabase?.createClient) {
      message("Unable to load Supabase client. Check your internet connection and refresh.");
      return;
    }
    client = window.supabase.createClient(PROJECT_URL, key);
    window.MAISON_SUPABASE = client;

    const { data:{session}, error } = await client.auth.getSession();
    if (error) { message(error.message); return; }
    if (session) return verifyProfile(session);

    document.getElementById("maison-login").addEventListener("submit", async e => {
      e.preventDefault();
      setBusy(true); message("");
      const email = document.getElementById("maison-email").value.trim();
      const password = document.getElementById("maison-password").value;
      const result = await client.auth.signInWithPassword({email,password});
      setBusy(false);
      if (result.error) { message(result.error.message); return; }
      await verifyProfile(result.data.session);
    });
  }

  async function verifyProfile(session) {
    message("Checking your account…", true);
    const { data:profile, error } = await client.from("profiles")
      .select("full_name, role, organization_id, is_active")
      .eq("user_id", session.user.id).maybeSingle();
    if (error) {
      message("Your account is signed in, but profile access failed: " + error.message);
      return;
    }
    if (!profile || !profile.is_active) {
      message("Your account has no active MAISON profile yet. Ask the Owner to configure access.");
      return;
    }
    window.MAISON_PROFILE = profile;
    const { data:membership, error:membershipError } = await client.from("property_memberships")
      .select("property_id, properties(name, city)")
      .eq("user_id", session.user.id).limit(1).maybeSingle();
    if (membershipError) {
      message("Profile loaded, but property access failed: " + membershipError.message);
      return;
    }
    if (!membership) {
      message("Your Owner account has no property assigned yet.");
      return;
    }
    window.MAISON_PROPERTY_ID = membership.property_id;
    const propertyName = membership.properties?.name || "MAISON property";
    const propertyCity = membership.properties?.city || "";
    const propertyLabel = document.getElementById("dashboard-property");
    if (propertyLabel) propertyLabel.textContent = propertyName + (propertyCity ? " · " + propertyCity : "") + " · Live operational overview";

    const name = document.querySelector(".avatar");
    if (name) name.textContent = (profile.full_name || "M").split(/\s+/).map(x=>x[0]).slice(0,2).join("").toUpperCase();
    const role = document.querySelector(".sidebar-bottom small");
    if (role) role.textContent = profile.role.toUpperCase().replaceAll("_"," ") + " · SECURE SESSION";
    overlay.classList.add("auth-hidden");
    if (typeof window.loadDashboard === "function") window.loadDashboard();
    document.body.classList.remove("auth-locked");
  }

  window.MAISON_SIGN_OUT = async () => {
    if (client) await client.auth.signOut();
    location.reload();
  };

  start().catch(err => message(err.message || "Unable to initialize authentication."));
})();