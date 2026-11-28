// Main links in the glass header: Home, Categories, Roadmap, Changelog, Users.
// Plain links, no data fetched; the current page gets aria-current.
import Component from "@glimmer/component";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";

const LINKS = [
  { label: "Home", href: "/", match: (u) => u === "/" || u.startsWith("/latest") || u.startsWith("/new") || u.startsWith("/top") || u.startsWith("/unread") },
  { label: "Categories", href: "/categories", match: (u) => u.startsWith("/categories") || (u.startsWith("/c/") && !u.startsWith("/c/roadmap") && !u.startsWith("/c/changelog")) },
  { label: "Roadmap", href: "/c/roadmap/10", match: (u) => u.startsWith("/c/roadmap") },
  { label: "Changelog", href: "/c/changelog/21", match: (u) => u.startsWith("/c/changelog") },
  { label: "Users", href: "/u", match: (u) => u === "/u" || u.startsWith("/u?") || u.startsWith("/badges") },
];

class AdaloNav extends Component {
  @service router;

  get links() {
    const url = this.router.currentURL || "/";
    return LINKS.map((l) => ({ ...l, on: l.match(url) }));
  }

  <template>
    <nav class="adalo-nav" aria-label="Main">
      {{#each this.links as |l|}}
        <a
          href={{l.href}}
          class={{if l.on "on"}}
          aria-current={{if l.on "page"}}
        >{{l.label}}</a>
      {{/each}}
    </nav>
  </template>
}

export default apiInitializer((api) => {
  api.renderInOutlet("before-header-panel", AdaloNav);
});
