// Topic page additions from the design:
// - breadcrumb above the title: Categories › Parent › Category
// - a row of stat tiles above the first post: Solved in …, replies, views, likes, people, created
// Everything comes from the topic already loaded on the page (no extra requests). The Solved
// tile uses the Solved plugin's accepted answer: its post time minus the topic's start time.
import Component from "@glimmer/component";
import { apiInitializer } from "discourse/lib/api";

const fmtNum = (n) =>
  n >= 10000 ? `${Math.round(n / 1000)}k` : n >= 1000 ? `${(n / 1000).toFixed(1)}k` : `${n}`;

function fmtDate(iso) {
  if (!iso) {
    return "";
  }
  const d = new Date(iso);
  const opts = { month: "short", day: "numeric" };
  if (d.getFullYear() !== new Date().getFullYear()) {
    opts.year = "numeric";
  }
  return d.toLocaleDateString(undefined, opts);
}

function fmtDuration(ms) {
  const mins = Math.max(1, Math.round(ms / 60000));
  if (mins < 60) {
    return `${mins}m`;
  }
  const h = Math.floor(mins / 60);
  if (h < 48) {
    const m = mins % 60;
    return m ? `${h}h ${m}m` : `${h}h`;
  }
  return `${Math.round(h / 24)}d`;
}

const hex = (c) => (c ? `#${c}` : "transparent");

class AdaloCrumb extends Component {
  get topic() {
    return this.args.outletArgs?.model;
  }

  get parent() {
    return this.topic?.category?.parentCategory;
  }

  get category() {
    return this.topic?.category;
  }

  <template>
    {{#if this.category}}
      <nav class="adalo-crumb" aria-label="Breadcrumb">
        <a href="/categories">Categories</a>
        {{#if this.parent}}
          <span class="adalo-crumb__sep" aria-hidden="true">›</span>
          <a href={{this.parent.url}}>
            <i style="background: {{hex this.parent.color}}"></i>{{this.parent.name}}
          </a>
        {{/if}}
        <span class="adalo-crumb__sep" aria-hidden="true">›</span>
        <a href={{this.category.url}} aria-current="page">
          <i style="background: {{hex this.category.color}}"></i>{{this.category.name}}
        </a>
      </nav>
    {{/if}}
  </template>
}

class AdaloTopicStats extends Component {
  get topic() {
    return this.args.outletArgs?.model;
  }

  get solved() {
    const t = this.topic;
    const a = t?.accepted_answers?.[0];
    if (!t?.has_accepted_answer || !a) {
      return null;
    }
    const took = new Date(a.created_at) - new Date(t.created_at);
    return {
      took: took > 0 ? fmtDuration(took) : null,
      who: a.username,
      post: a.post_number,
      url: a.url,
    };
  }

  get replies() {
    return fmtNum(Math.max(0, (this.topic?.posts_count || 1) - 1));
  }

  get views() {
    return fmtNum(this.topic?.views || 0);
  }

  get likes() {
    return fmtNum(this.topic?.like_count || 0);
  }

  get people() {
    return (this.topic?.details?.participants || []).slice(0, 3).map((p) => ({
      name: p.username,
      src: (p.avatar_template || "").replace("{size}", "48"),
    }));
  }

  get peopleCount() {
    return this.topic?.participant_count || this.people.length;
  }

  get created() {
    return fmtDate(this.topic?.created_at);
  }

  get closedNote() {
    return this.topic?.closed ? "created · now closed" : "created";
  }

  <template>
    {{#if this.topic.id}}
      <div class="adalo-stats" role="list" aria-label="About this topic">
        {{#if this.solved}}
          <a class="adalo-stat adalo-stat--ok" href={{this.solved.url}} role="listitem">
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5" /></svg>
            <span>
              {{#if this.solved.took}}
                <b>Solved in {{this.solved.took}}</b>
              {{else}}
                <b>Solved</b>
              {{/if}}
              <small>by {{this.solved.who}}, post #{{this.solved.post}}</small>
            </span>
          </a>
        {{/if}}
        <div class="adalo-stat" role="listitem"><span><b>{{this.replies}}</b><small>replies</small></span></div>
        <div class="adalo-stat" role="listitem"><span><b>{{this.views}}</b><small>views</small></span></div>
        <div class="adalo-stat" role="listitem"><span><b>{{this.likes}}</b><small>likes</small></span></div>
        {{#if this.people.length}}
          <div class="adalo-stat" role="listitem">
            <span class="adalo-stat__faces" aria-hidden="true">
              {{#each this.people as |p|}}<img src={{p.src}} alt="" title={{p.name}} />{{/each}}
            </span>
            <span><b>{{this.peopleCount}}</b><small>people</small></span>
          </div>
        {{/if}}
        <div class="adalo-stat" role="listitem"><span><b>{{this.created}}</b><small>{{this.closedNote}}</small></span></div>
      </div>
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  api.renderInOutlet("topic-above-post-stream", AdaloCrumb);
  api.renderInOutlet("topic-above-posts", AdaloTopicStats);
});
