// Phone bottom bar (phones only): Home, Search, New topic (+), Alerts, You.
// Visitors who aren't signed in get Categories and Log in in place of Alerts and You.
// Plain links to core pages; the unread count comes from the signed-in user already in memory.
// Alerts opens Discourse's own user menu (notifications first) through the header button it
// replaces, and falls back to the notifications page if that button isn't there.
import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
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

  get onYou() {
    const u = this.currentUser;
    return (
      !!u &&
      this.url.startsWith(`/u/${encodeURIComponent(u.username)}`) &&
      !this.onAlerts
    );
  }

  get onCategories() {
    return !this.currentUser && this.url.startsWith("/categories");
  }

  get onAlerts() {
    const u = this.currentUser;
    return !!u && this.url.startsWith(`/u/${encodeURIComponent(u.username)}/notifications`);
  }

  // which slot the sliding indicator sits under (the + in the middle is slot 2)
  get slotClass() {
    if (this.onHome) {
      return "at-0";
    }
    if (this.onSearch) {
      return "at-1";
    }
    if (this.onAlerts || this.onCategories) {
      return "at-3";
    }
    if (this.onYou) {
      return "at-4";
    }
    return "at-none";
  }

  get avatar() {
    const t = this.currentUser?.avatar_template || "";
    return t.replace("{size}", "48");
  }

  get youHref() {
    return `/u/${encodeURIComponent(this.currentUser.username)}/summary`;
  }

  get alertsHref() {
    return `/u/${encodeURIComponent(this.currentUser.username)}/notifications`;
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

  @action
  openAlerts(event) {
    const trigger = document.querySelector(
      ".d-header .header-dropdown-toggle.current-user button"
    );
    if (trigger) {
      event.preventDefault();
      trigger.click();
    }
  }

  <template>
    {{#if this.show}}
      <nav class="adalo-tabbar {{this.slotClass}}" aria-label="Phone navigation">
        <span class="adalo-tabbar__island" aria-hidden="true"></span>
        <span class="adalo-tabbar__ring" aria-hidden="true"></span>
        <span class="adalo-tabbar__blob" aria-hidden="true"></span>

        <a href="/" class={{if this.onHome "on"}} aria-current={{if this.onHome "page"}}>
          <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.home}} /></svg>
          <span>Home</span>
        </a>
        <a href="/search" class={{if this.onSearch "on"}} aria-current={{if this.onSearch "page"}}>
          <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.search}} /></svg>
          <span>Search</span>
        </a>
        <a href="/new-topic" class="adalo-tabbar__fab" aria-label="New topic">
          <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.plus}} /></svg>
        </a>

        {{#if this.currentUser}}
          <a
            href={{this.alertsHref}}
            class={{if this.onAlerts "on"}}
            aria-current={{if this.onAlerts "page"}}
            {{on "click" this.openAlerts}}
          >
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.bell}} /></svg>
            <span>Alerts</span>
            {{#if this.unread}}
              <b class="adalo-tabbar__badge" aria-label="{{this.unread}} unread">{{this.unread}}</b>
            {{/if}}
          </a>
          <a href={{this.youHref}} class={{if this.onYou "on"}} aria-current={{if this.onYou "page"}}>
            <img src={{this.avatar}} alt="" class="adalo-tabbar__me" />
            <span>You</span>
          </a>
        {{else}}
          <a href="/categories" class={{if this.onCategories "on"}} aria-current={{if this.onCategories "page"}}>
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.grid}} /></svg>
            <span>Categories</span>
          </a>
          <a href="/login">
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{ICON.login}} /></svg>
            <span>Log in</span>
          </a>
        {{/if}}
      </nav>
    {{/if}}
  </template>
}

// Hide the bar while scrolling down to read, bring it back on the slightest scroll up.
// One passive listener, at most one class change per animation frame.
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
  if (api.container.lookup("service:site").mobileView) {
    hideOnScroll();
    // every new page starts with the bar visible
    api.onPageChange(() => document.body.classList.remove("adalo-bar-tucked"));
  }
});
