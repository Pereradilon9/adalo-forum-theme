// Home hero: a time-of-day greeting in the welcome banner's headline slot, and quick links
// under its search box. Core keeps the banner, the photo slot and the search itself.
// No requests: the name and username come from the signed-in user already in memory.
import Component from "@glimmer/component";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";

function partOfDay() {
  const h = new Date().getHours();
  if (h < 5) {
    return "Good evening";
  }
  if (h < 12) {
    return "Good morning";
  }
  if (h < 18) {
    return "Good afternoon";
  }
  return "Good evening";
}

class AdaloGreeting extends Component {
  @service currentUser;

  get hello() {
    return partOfDay();
  }

  get firstName() {
    const u = this.currentUser;
    if (!u) {
      return null;
    }
    const full = (u.name || "").trim();
    return full ? full.split(/\s+/)[0] : u.username;
  }

  <template>
    <div class="adalo-greet">
      {{#if this.firstName}}
        <h1 class="adalo-greet__title">{{this.hello}},
          <b>{{this.firstName}}!</b></h1>
      {{else}}
        <h1 class="adalo-greet__title">Welcome to the
          <b>Adalo community</b></h1>
        <p class="adalo-greet__sub">Ask questions, share what you've made and
          vote on what Adalo builds next.</p>
      {{/if}}
    </div>
  </template>
}

const ICONS = {
  topics: "M4 5h16M4 12h16M4 19h10",
  bookmarks: "M6 3h12v18l-6-4-6 4z",
  messages: "M4 5h16v12H8l-4 4z",
  drafts: "M4 20h4L19 9l-4-4L4 16zM14 6l4 4",
};

class AdaloQuickLinks extends Component {
  @service currentUser;

  get links() {
    const u = this.currentUser;
    if (!u) {
      return [];
    }
    const base = `/u/${encodeURIComponent(u.username)}`;
    return [
      { label: "Your topics", href: `${base}/activity/topics`, d: ICONS.topics },
      { label: "Bookmarks", href: `${base}/activity/bookmarks`, d: ICONS.bookmarks },
      { label: "Messages", href: `${base}/messages`, d: ICONS.messages },
      { label: "Drafts", href: `${base}/activity/drafts`, d: ICONS.drafts },
    ];
  }

  <template>
    {{#if this.links.length}}
      <nav class="adalo-quick" aria-label="Your shortcuts">
        {{#each this.links as |l|}}
          <a href={{l.href}}>
            <svg
              viewBox="0 0 24 24"
              width="16"
              height="16"
              aria-hidden="true"
              fill="none"
              stroke="currentColor"
              stroke-width="1.8"
              stroke-linecap="round"
              stroke-linejoin="round"
            ><path d={{l.d}} /></svg>
            {{l.label}}
          </a>
        {{/each}}
      </nav>
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  api.renderInOutlet("welcome-banner-below-headline", AdaloGreeting);
  api.renderInOutlet("welcome-banner-below-input", AdaloQuickLinks);
});
