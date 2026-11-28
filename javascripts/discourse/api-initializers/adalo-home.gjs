// Home, built like the approved canvas. On the home lists (Latest / New / Top) the theme wraps core's
// list area (the "discovery-list-area" wrapper outlet) and lays it out itself:
//   pinned topic card · a list card with the tabs in its header and core's real topic list inside ·
//   and, on wide desktop screens, a sidebar: Categories with photos, Most wanted roadmap ideas,
//   Top Builders this year.
// Core's list keeps working as-is (infinite scroll, read state, keyboard shortcuts) because it is
// rendered through {{yield}}. Everywhere else the outlet renders core's content untouched.
// Data: categories come from what Discourse already loaded (free). Roadmap and Top Builders are one
// small public request each, made once per visit and only when this sidebar is on screen.
import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import { ajax } from "discourse/lib/ajax";
import bodyClass from "discourse/helpers/body-class";
import { apiInitializer } from "discourse/lib/api";

const HOME = /^\/(latest|new|unread|top)?(\?.*)?$/;
const LIST_ROUTES = [
  "discovery.latest",
  "discovery.new",
  "discovery.unread",
  "discovery.top",
  "discovery.hot",
];
const ROADMAP_ID = 10;
const SHOW_CATEGORIES = 6;

let cache = null; // { roadmap, builders } for this visit

const fmtNum = (n) =>
  n >= 10000 ? `${Math.round(n / 1000)}k` : n >= 1000 ? `${(n / 1000).toFixed(1)}k` : `${n}`;
const avatar = (t, size = 48) => (t || "").replace("{size}", size);
const STATUS = ["completed", "in-progress", "planned", "backlog", "partially-done", "open"];

class AdaloHomeSide extends Component {
  @service site;
  @service router;

  @tracked roadmap = cache?.roadmap || null;
  @tracked builders = cache?.builders || null;

  constructor() {
    super(...arguments);
    if (this.show && !cache) {
      this.load();
    }
  }

  // topic lists on the home page only (Latest, New, Top), never the Categories page or a category
  get show() {
    const route = this.router.currentRouteName || "";
    return (
      !this.site.mobileView &&
      LIST_ROUTES.includes(route) &&
      HOME.test(this.router.currentURL || "/")
    );
  }

  get categories() {
    const all = this.site.categories || [];
    const totals = {};
    all.forEach((c) => {
      const top = c.parent_category_id || c.id;
      totals[top] = (totals[top] || 0) + (c.topic_count || 0);
    });
    const uploads = (typeof settings !== "undefined" && settings.theme_uploads) || {};
    return all
      .filter((c) => !c.parent_category_id && c.slug !== "uncategorized" && !c.read_restricted)
      .slice(0, SHOW_CATEGORIES)
      .map((c) => ({
        name: c.name,
        url: c.url || `/c/${c.slug}/${c.id}`,
        color: `#${c.color}`,
        photo: c.uploaded_background?.url || uploads[`cat-${c.slug}`] || null,
        count: fmtNum(totals[c.id] || 0),
      }));
  }

  async load() {
    const [rm, dir] = await Promise.allSettled([
      ajax(`/c/${ROADMAP_ID}/l/latest.json`, { data: { order: "votes", per_page: 3 } }),
      ajax("/directory_items.json", { data: { period: "yearly", order: "likes_received" } }),
    ]);
    const roadmap =
      rm.status === "fulfilled"
        ? (rm.value.topic_list?.topics || []).slice(0, 3).map((t) => {
            const tags = (t.tags || []).map((x) => x.name || x);
            return {
              title: t.title,
              url: `/t/${t.slug}/${t.id}`,
              votes: fmtNum(t.vote_count || 0),
              replies: Math.max(0, (t.posts_count || 1) - 1),
              status: (tags.find((x) => STATUS.includes(x)) || "").replace("-", " "),
            };
          })
        : [];
    const builders =
      dir.status === "fulfilled"
        ? (dir.value.directory_items || []).slice(0, 4).map((d) => ({
            name: d.user.username,
            title: d.user.title || "",
            src: avatar(d.user.avatar_template),
            url: `/u/${encodeURIComponent(d.user.username)}`,
            likes: fmtNum(d.likes_received || 0),
          }))
        : [];
    cache = { roadmap, builders };
    if (!this.isDestroying && !this.isDestroyed) {
      this.roadmap = roadmap;
      this.builders = builders;
    }
  }

  <template>
    {{#if this.show}}
      <aside class="adalo-side" aria-label="Around the forum">
        <section class="adalo-side__card">
          <header><h2>Categories</h2><a href="/categories">All</a></header>
          {{#each this.categories as |c|}}
            <a class="adalo-cat" href={{c.url}}>
              <span class="adalo-cat__photo">
                {{#if c.photo}}<img src={{c.photo}} alt="" loading="lazy" />{{/if}}
                <i style="background: {{c.color}}"></i>
              </span>
              <span class="adalo-cat__name">{{c.name}}</span>
              <span class="adalo-cat__n">{{c.count}}</span>
            </a>
          {{/each}}
        </section>

        {{#if this.roadmap.length}}
          <section class="adalo-side__card">
            <header><h2>Most wanted</h2><a href="/c/{{ROADMAP_ID}}">Roadmap</a></header>
            {{#each this.roadmap as |r|}}
              <a class="adalo-idea" href={{r.url}}>
                <span class="adalo-idea__votes"><b>{{r.votes}}</b><small>votes</small></span>
                <span class="adalo-idea__text">
                  <b>{{r.title}}</b>
                  <small>{{r.replies}} replies{{#if r.status}} · {{r.status}}{{/if}}</small>
                </span>
              </a>
            {{/each}}
          </section>
        {{/if}}

        {{#if this.builders.length}}
          <section class="adalo-side__card">
            <header><h2>Top Builders this year</h2><a href="/u">Users</a></header>
            {{#each this.builders as |u|}}
              <a class="adalo-builder" href={{u.url}}>
                <img src={{u.src}} alt="" loading="lazy" />
                <span><b>{{u.name}}</b><small>{{u.title}}</small></span>
                <span class="adalo-builder__n">{{u.likes}} <small>likes</small></span>
              </a>
            {{/each}}
          </section>
        {{/if}}
      </aside>
    {{/if}}
  </template>
}

const isHomeList = (router) =>
  LIST_ROUTES.includes(router.currentRouteName || "") && HOME.test(router.currentURL || "/");

class AdaloHome extends Component {
  @service router;

  get isHome() {
    return isHomeList(this.router);
  }

  // "/" is Home: a short list and a "View all topics" button. /latest, /new and /top are the
  // full lists that keep loading as you scroll.
  get isRoot() {
    return /^\/(\?.*)?$/.test(this.router.currentURL || "/");
  }

  get route() {
    return this.router.currentRouteName || "";
  }

  get showPinned() {
    return this.isRoot && !!this.pinned;
  }

  get listTitle() {
    const r = this.route;
    if (r === "discovery.new" || r === "discovery.unread") {
      return "New topics";
    }
    if (r === "discovery.top") {
      return "Top topics";
    }
    return "Latest topics";
  }

  get tabs() {
    const r = this.route;
    return [
      { label: "Latest", href: "/latest", on: r === "discovery.latest" },
      { label: "New", href: "/new", on: r === "discovery.new" || r === "discovery.unread" },
      { label: "Top", href: "/top", on: r === "discovery.top" },
    ];
  }

  // the first pinned topic becomes the big card above the list (and its row is hidden below)
  get pinned() {
    // core's discovery model is { list, filterType }: the topics live on model.list
    const model = this.args.outletArgs?.model;
    const topics = model?.list?.topics || model?.topics || [];
    const t = topics.find((x) => x.pinned);
    if (!t) {
      return null;
    }
    return {
      id: t.id,
      title: t.title,
      url: t.url || `/t/${t.slug}/${t.id}`,
      excerpt: t.excerpt ? trustHTML(t.excerpt) : null,
      category: t.category?.name,
      color: t.category ? `#${t.category.color}` : "transparent",
      replies: Math.max(0, (t.posts_count || 1) - 1),
      faces: (t.posters || [])
        .slice(0, 4)
        .map((p) => p.user?.avatar_template)
        .filter(Boolean)
        .map((a) => avatar(a, 48)),
      hideRow: trustHTML(`.topic-list-item[data-topic-id="${Number(t.id)}"]{display:none}`),
    };
  }

  <template>
    {{#if this.isHome}}
      {{bodyClass "adalo-home-page"}}
      {{#if this.isRoot}}{{bodyClass "adalo-home-root"}}{{/if}}
      <div class="adalo-home {{unless this.isRoot 'adalo-home--list'}}">
        <div class="adalo-home__main">
          {{#unless this.isRoot}}
            <h1 class="adalo-home__title">{{this.listTitle}}</h1>
          {{/unless}}
          {{#if this.showPinned}}
            <style>{{this.pinned.hideRow}}</style>
            <a class="adalo-pin" href={{this.pinned.url}}>
              <span class="adalo-pin__meta">
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M9 4h6l-1 6 4 4H6l4-4zM12 14v6" /></svg>
                Pinned
                {{#if this.pinned.category}}
                  · <i style="background: {{this.pinned.color}}"></i>{{this.pinned.category}}
                {{/if}}
              </span>
              <span class="adalo-pin__body">
                <span class="adalo-pin__text">
                  <b>{{this.pinned.title}}</b>
                  {{#if this.pinned.excerpt}}<small>{{this.pinned.excerpt}}</small>{{/if}}
                </span>
                <span class="adalo-pin__side">
                  <span class="adalo-pin__faces">
                    {{#each this.pinned.faces as |src|}}<img src={{src}} alt="" />{{/each}}
                  </span>
                  <span class="adalo-pin__n"><b>{{this.pinned.replies}}</b><small>replies</small></span>
                </span>
              </span>
            </a>
          {{/if}}

          <section class="adalo-home__list">
            <header class="adalo-home__tabs">
              <nav aria-label="Topic lists">
                {{#each this.tabs as |t|}}
                  <a href={{t.href}} class={{if t.on "on"}} aria-current={{if t.on "page"}}>{{t.label}}</a>
                {{/each}}
              </nav>
              <a class="adalo-home__all" href="/latest">All topics</a>
            </header>
            {{yield}}
            {{#if this.isRoot}}
              <a class="adalo-home__more" href="/latest">
                View all topics
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6" /></svg>
              </a>
            {{/if}}
          </section>
        </div>
        {{#if this.isRoot}}<AdaloHomeSide />{{/if}}
      </div>
    {{else}}
      {{yield}}
    {{/if}}
  </template>
}

// New topic in the desktop header, like the canvas (phones use the + in the bottom bar)
class AdaloHeaderNew extends Component {
  @service site;
  @service currentUser;

  <template>
    {{#if this.currentUser}}
      {{#unless this.site.mobileView}}
        <a class="adalo-new" href="/new-topic">
          <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 5v14M5 12h14" /></svg>
          <span>New topic</span>
        </a>
      {{/unless}}
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  api.renderInOutlet("discovery-list-area", AdaloHome);
  api.renderInOutlet("after-header-panel", AdaloHeaderNew);
});
