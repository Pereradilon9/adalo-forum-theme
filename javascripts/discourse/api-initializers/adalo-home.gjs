// Home sidebar (desktop, home lists only): Categories with photos, the most-voted Roadmap ideas,
// and this year's Top Builders. It sits at the top of the list area; CSS turns it into a right
// column on wide screens (lists.scss).
// Data: categories come from what Discourse already loaded (free). Roadmap and Top Builders are one
// small public request each, made once per visit and only when this sidebar is on screen.
import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { service } from "@ember/service";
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
      {{bodyClass "adalo-has-side"}}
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

export default apiInitializer((api) => {
  api.renderInOutlet("discovery-list-container-top", AdaloHomeSide);
});
