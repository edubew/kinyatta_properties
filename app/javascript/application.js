// Rails public property assistant
document.addEventListener("DOMContentLoaded", () => {
  const root = document.querySelector(".property-assistant");
  if (!root) return;

  const toggle = root.querySelector(".property-assistant__button");
  const panel = root.querySelector(".property-assistant__panel");
  const closeButton = root.querySelector(".property-assistant__close");
  const messages = root.querySelector(".property-assistant__messages");
  const controls = root.querySelector(".property-assistant__controls");
  const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content;
  let history = [];

  const escapeHtml = (value) => {
    const element = document.createElement("div");
    element.textContent = value == null ? "" : String(value);
    return element.innerHTML;
  };

  const addMessage = (text, type = "assistant") => {
    const message = document.createElement("div");
    message.className = `property-assistant__message property-assistant__message--${type}`;
    message.innerHTML = text;
    messages.appendChild(message);
    messages.scrollTop = messages.scrollHeight;
  };

  const setControls = (html) => {
    controls.innerHTML = html;
  };

  const restart = () => {
    history = [];
    messages.innerHTML = "";
    addMessage("Welcome to Leuk Properties. What would you like to do?");
    setControls(`
      <button type="button" data-assistant-action="find">Find a property</button>
      <button type="button" data-assistant-action="list">List my property</button>
      <button type="button" data-assistant-action="viewing">Book a viewing</button>
      <button type="button" data-assistant-action="question">Ask a question</button>
      <button type="button" data-assistant-action="agent">Speak to an agent</button>
    `);
  };

  const openPanel = () => {
    panel.hidden = false;
    toggle.setAttribute("aria-expanded", "true");
    if (!messages.children.length) restart();
  };

  toggle.addEventListener("click", () => {
    if (panel.hidden) openPanel();
    else {
      panel.hidden = true;
      toggle.setAttribute("aria-expanded", "false");
    }
  });

  closeButton.addEventListener("click", () => {
    panel.hidden = true;
    toggle.setAttribute("aria-expanded", "false");
    toggle.focus();
  });

  const navButtons = (includeBack = true) => `
    <div class="property-assistant__nav">
      ${includeBack ? '<button type="button" data-assistant-action="back">Back</button>' : ""}
      <button type="button" data-assistant-action="restart">Restart</button>
    </div>
  `;

  const findProperty = () => {
    history.push(findProperty);
    addMessage("Great. Let us narrow down the right listings.", "user");
    setControls(`
      <form class="property-assistant__form" id="assistant-property-search">
        <label>Purpose
          <select name="purpose" required>
            <option value="sale">Buy</option>
            <option value="rent">Rent</option>
          </select>
        </label>
        <label>Property type
          <select name="kind">
            <option value="">Any type</option>
            <option value="house">House</option>
            <option value="apartment">Apartment</option>
            <option value="land">Land</option>
          </select>
        </label>
        <label>Preferred location
          <input name="location" placeholder="Area or neighbourhood">
        </label>
        <label>Maximum budget (KES)
          <input name="budget" type="number" min="0" step="100000" placeholder="e.g. 30000000">
        </label>
        <label>Bedrooms
          <select name="beds">
            <option value="">Any bedrooms</option>
            <option value="1">1+</option>
            <option value="2">2+</option>
            <option value="3">3+</option>
            <option value="4">4+</option>
            <option value="5">5+</option>
          </select>
        </label>
        <button type="submit">Show matching properties</button>
      </form>
      ${navButtons()}
    `);
  };

  controls.addEventListener("submit", async (event) => {
    event.preventDefault();
    const form = event.target;

    if (form.id === "assistant-property-search") {
      const parameters = new URLSearchParams(new FormData(form));
      addMessage("Searching published listings...", "user");
      const response = await fetch(`/property_assistant/search?${parameters}`);
      const data = await response.json();
      if (!data.properties.length) {
        addMessage("No published listings match those details. Try a wider location or budget.");
        setControls(`
          <button type="button" data-assistant-action="find">Broaden my search</button>
          <a href="/contact">Ask about other options</a>
          ${navButtons()}
        `);
        return;
      }

      addMessage(`I found ${data.properties.length} matching ${data.properties.length === 1 ? "property" : "properties"}.`);
      setControls(`
        <div class="property-assistant__results">
          ${data.properties.map((property) => `
            <article>
              <strong>${escapeHtml(property.title)}</strong>
              <span>${escapeHtml(property.location)} · ${escapeHtml(property.price)}</span>
              <a href="${escapeHtml(property.url)}">View details</a>
            </article>
          `).join("")}
        </div>
        ${navButtons()}
      `);
    }

    if (form.id === "assistant-viewing-form") {
      const response = await fetch("/property_assistant/submit", {
        method: "POST",
        headers: { "Content-Type": "application/json", "X-CSRF-Token": csrfToken },
        body: JSON.stringify(Object.assign({ flow: "viewing" }, Object.fromEntries(new FormData(form))))
      });
      const data = await response.json();
      addMessage(data.success ? data.message : data.error, data.success ? "assistant" : "assistant");
      if (data.success) setControls(navButtons());
    }

    if (form.id === "assistant-question-form") {
      const response = await fetch("/property_assistant/submit", {
        method: "POST",
        headers: { "Content-Type": "application/json", "X-CSRF-Token": csrfToken },
        body: JSON.stringify(Object.assign({ flow: "question" }, Object.fromEntries(new FormData(form))))
      });
      const data = await response.json();
      addMessage(data.success ? data.message : data.error);
      if (data.success) setControls(navButtons());
    }
  });

  const viewingForm = async () => {
    history.push(viewingForm);
    addMessage("Choose a published property and tell us when you would like to visit.", "user");
    const response = await fetch("/property_assistant/search");
    let properties = [];
    if (response.ok) {
      const data = await response.json();
      properties = data.properties;
    }

    setControls(`
      <form class="property-assistant__form" id="assistant-viewing-form">
        <label>Property
          <select name="property_id" required>
            <option value="">Select a property</option>
            ${properties.map((property) => `<option value="${property.id}">${escapeHtml(property.title)} - ${escapeHtml(property.location)}</option>`).join("")}
          </select>
        </label>
        <label>Your name<input name="name" required autocomplete="name"></label>
        <label>Phone<input name="phone" required autocomplete="tel" placeholder="+254"></label>
        <label>Email<input name="email" type="email" autocomplete="email"></label>
        <label>Preferred date<input name="preferred_date" type="date"></label>
        <label>Preferred time<input name="preferred_time" type="time"></label>
        <label>Message<textarea name="message" rows="3" placeholder="Any additional details"></textarea></label>
        <button type="submit">Send viewing request</button>
      </form>
      ${navButtons()}
    `);
  };

  const questionForm = () => {
    history.push(questionForm);
    addMessage("Ask us a general property question.", "user");
    setControls(`
      <form class="property-assistant__form" id="assistant-question-form">
        <label>Your name<input name="name" required autocomplete="name"></label>
        <label>Phone<input name="phone" required autocomplete="tel" placeholder="+254"></label>
        <label>Email<input name="email" type="email" autocomplete="email"></label>
        <label>Question<textarea name="message" required rows="4"></textarea></label>
        <button type="submit">Send question</button>
      </form>
      ${navButtons()}
    `);
  };

  const agentLinks = async () => {
    history.push(agentLinks);
    addMessage("Our published agent contacts are below.", "user");
    const response = await fetch("/property_assistant/agents");
    const data = await response.json();
    if (!data.agents.length) {
      addMessage("No active agent contacts are currently configured.");
      setControls(navButtons());
      return;
    }
    setControls(`
      <div class="property-assistant__agents">
        ${data.agents.map((agent) => `
          <article>
            <strong>${escapeHtml(agent.name)}</strong>
            <a href="${escapeHtml(agent.tel_url)}">Call ${escapeHtml(agent.phone)}</a>
            <a href="${escapeHtml(agent.whatsapp_url)}" target="_blank" rel="noopener">WhatsApp</a>
          </article>
        `).join("")}
      </div>
      ${navButtons()}
    `);
  };

  controls.addEventListener("click", (event) => {
    const button = event.target.closest("[data-assistant-action]");
    if (!button) return;
    const action = button.dataset.assistantAction;
    if (action === "find") findProperty();
    if (action === "list") {
      addMessage("Our listing request form collects the property details and current requirements.", "user");
      setControls(`<a href="/listing_requests/new">Open List Your Property</a>${navButtons()}`);
    }
    if (action === "viewing") viewingForm();
    if (action === "question") questionForm();
    if (action === "agent") agentLinks();
    if (action === "restart") restart();
    if (action === "back") {
      history.pop();
      if (history.length) history.pop()();
      else restart();
    }
  });

  restart();
});
