// Sends the login form to the backend API as JSON.
const form = document.getElementById("login-form");
const result = document.getElementById("result");
const protocol = document.getElementById("protocol");

// Show the audience if the page is served over HTTP or HTTPS
const secure = window.location.protocol === "https:";
protocol.textContent = secure
  ? "Connection: HTTPS (encrypted)"
  : "Connection: HTTP (NOT encrypted - anyone on the network can read it)";
protocol.className = "protocol " + (secure ? "ok" : "bad");

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  result.textContent = "...";
  result.className = "";
  try {
    const response = await fetch("/api/login", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        username: document.getElementById("username").value,
        password: document.getElementById("password").value,
      }),
    });
    if (response.status === 403) {
      result.textContent = "Blocked by the firewall (WAF): attack detected";
      result.className = "bad";
      return;
    }
    const data = await response.json();
    result.textContent = data.ok ? `${data.message} (role: ${data.role})` : data.message;
    result.className = data.ok ? "ok" : "bad";
  } catch (err) {
    result.textContent = "Server unreachable";
    result.className = "bad";
  }
});
