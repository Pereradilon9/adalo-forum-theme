// Back button at the start of the header, on every page below the top level (topics, categories,
// profiles, tags, search, badges...). Desktop and phones.
// - Came from another forum page: behaves exactly like the browser's back (scroll position kept).
// - Landed here from outside (Google, Slack, email): goes to the topic's category, else Home,
//   so it never takes people off the forum.
import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";

// top-level pages reached from the main nav: no back button there
const TOP_LEVEL = /^\/(latest|new|unread|top|hot|categories)?(\?.*)?$/;

let pagesSeen = 0;

class AdaloBack extends Component {
  @service router;

  get show() {
    const url = this.router.currentURL || "/";
    return !TOP_LEVEL.test(url);
  }

  get fallbackUrl() {
    try {
      const route = this.router.currentRoute;
      const topic = route?.parent?.attributes || route?.attributes;
      const categoryUrl = topic?.category?.url;
      if (categoryUrl) {
        return categoryUrl;
      }
    } catch {
      // fall through to Home
    }
    return "/";
  }

  @action
  goBack(event) {
    event.preventDefault();
    if (pagesSeen > 1 && window.history.length > 1) {
      window.history.back();
    } else {
      this.router.transitionTo(this.fallbackUrl);
    }
  }

  <template>
    {{#if this.show}}
      <button
        type="button"
        class="adalo-back btn-flat"
        aria-label="Back"
        title="Back"
        {{on "click" this.goBack}}
      >
        <svg
          viewBox="0 0 24 24"
          width="20"
          height="20"
          aria-hidden="true"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
          stroke-linecap="round"
          stroke-linejoin="round"
        ><path d="M15 5l-7 7 7 7" /></svg>
      </button>
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  api.onPageChange(() => {
    pagesSeen++;
  });
  api.renderInOutlet("header-contents__before", AdaloBack);
});
