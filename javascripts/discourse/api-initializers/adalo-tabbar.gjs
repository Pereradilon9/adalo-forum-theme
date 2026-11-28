// Phone bottom bar (phones only): a floating pill of tabs plus a separate round New topic button.
// Tabs: Home, Search, Alerts, You. Visitors who aren't signed in get Categories and Log in instead
// of Alerts and You. The active tab grows into a pill with its label.
// Plain links to core pages; the unread count comes from the signed-in user already in memory.
import Component from "@glimmer/component";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";

const ICON = {
  home: "M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z",
  search: "M11 4a7 7 0 1 1 0 14 7 7 0 0 1 0-14zM20 20l-4-4",
  plus: "M12 5v14M5 12h14",
  bell: "M6 16V11a6 6 0 1 1 12 0v5l2 2H4zM10 20a2 2 0 0 0 4 0",
  grid: "M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z",
  login: "M10 17l5-5-5-5M15 12H3M14 4h5a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-5",
};

class AdaloTabbar extends Component {
  @service site;
  @service router;
  @service currentUser;

  get show() {
    return this.site.mobileView;
  }

  get url() {
    return this.router.currentURL || "/";
  }

  get userBase() {
    return `/u/${encodeURIComponent(this.currentUser?.username || "")}`;
  }

  get onHome() {
    // signed-out visitors have their own Categories tab, so /categories isn't Home for them
    const top = this.currentUser
      ? /^\/(latest|new|unread|top|categories)?(\?.*)?$/
      : /^\/(latest|new|unread|top)?(\?.*)?$/;
    return top.test(this.url);
  }

  get onSearch() {
    return this.url.startsWith("/search");
  }

  get onAlerts() {
    return !!this.currentUser && this.url.startsWith(`${this.userBase}/notifications`);
  }

  get onYou() {
    return !!this.currentUser && this.url.startsWith(this.userBase) && !this.onAlerts;
  }

  get onCategories() {
    return !this.currentUser && this.url.startsWith("/categories");
  }

  get avatar() {
    const t = this.currentUser?.avatar_template || "";
    return t.replace("{size}", "64");
  }

  get unread() {
    const u = this.currentUser;
    if (!u) {
      return 0;
    }
    const n =
      u.all_unread_notifications_count ??
      (u.unread_notifications || 0) + (u.unread_high_priority_notifications || 0);
    return n > 99 ? "99+" : n;
  }

  <template>
    {{#if this.show}}
      <nav class="adalo-tabbar" aria-label="Phone navigation">
        <div class="adalo-tabbar__pill">
          <a href="/" class="adalo-tab {{if this.onHome 'on'}}" aria-current={{if this.onHome "page"}}>
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.home}} /></svg>
            <span class="adalo-tab__label">Home</span>
          </a>
          <a href="/search" class="adalo-tab {{if this.onSearch 'on'}}" aria-current={{if this.onSearch "page"}}>
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.search}} /></svg>
            <span class="adalo-tab__label">Search</span>
          </a>
          {{#if this.currentUser}}
            <a
              href="{{this.userBase}}/notifications"
              class="adalo-tab {{if this.onAlerts 'on'}}"
              aria-current={{if this.onAlerts "page"}}
            >
              <span class="adalo-tab__icon">
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.bell}} /></svg>
                {{#if this.unread}}
                  <b class="adalo-tab__badge" aria-label="{{this.unread}} unread">{{this.unread}}</b>
                {{/if}}
              </span>
              <span class="adalo-tab__label">Alerts</span>
            </a>
            <a
              href="{{this.userBase}}/summary"
              class="adalo-tab {{if this.onYou 'on'}}"
              aria-current={{if this.onYou "page"}}
            >
              <img src={{this.avatar}} alt="" class="adalo-tab__me" />
              <span class="adalo-tab__label">You</span>
            </a>
          {{else}}
            <a href="/categories" class="adalo-tab {{if this.onCategories 'on'}}" aria-current={{if this.onCategories "page"}}>
              <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.grid}} /></svg>
              <span class="adalo-tab__label">Categories</span>
            </a>
            <a href="/login" class="adalo-tab">
              <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.login}} /></svg>
              <span class="adalo-tab__label">Log in</span>
            </a>
          {{/if}}
        </div>
        <a href="/new-topic" class="adalo-tabbar__fab" aria-label="New topic">
          <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.plus}} /></svg>
        </a>
      </nav>
    {{/if}}
  </template>
}

// Hide the bar while scrolling down to read; bring it back on the slightest scroll up or at the
// end of the page. One passive listener, at most one class change per animation frame. It only
// toggles a body class, so on desktop (no bar) it changes nothing.
function hideOnScroll() {
  let lastY = window.scrollY;
  let ticking = false;
  const update = () => {
    const y = window.scrollY;
    const nearBottom = window.innerHeight + y >= document.documentElement.scrollHeight - 80;
    if (y > lastY + 6 && y > 120 && !nearBottom) {
      document.body.classList.add("adalo-bar-tucked");
    } else if (y < lastY - 6 || y <= 120 || nearBottom) {
      document.body.classList.remove("adalo-bar-tucked");
    }
    lastY = y;
    ticking = false;
  };
  window.addEventListener(
    "scroll",
    () => {
      if (!ticking) {
        ticking = true;
        window.requestAnimationFrame(update);
      }
    },
    { passive: true }
  );
}

export default apiInitializer((api) => {
  api.renderInOutlet("below-footer", AdaloTabbar);
  // no viewport check here: reading the phone/desktop flag while the app starts is what
  // triggered Discourse's "static-viewport-initialization" notice
  hideOnScroll();
  api.onPageChange(() => document.body.classList.remove("adalo-bar-tucked"));
});
