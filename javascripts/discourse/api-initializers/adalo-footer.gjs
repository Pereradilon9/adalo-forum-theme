// Footer like the canvas: a landscape photo (Day / Night) fading up from the page, the logo and
// community line, social links, three link columns (Community, Learn, Adalo) and a legal row.
// It follows core's showFooter, so on lists that keep loading it appears once the list ends.
// On Home ("/") the list is short, so it always shows there.
import Component from "@glimmer/component";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";

const SOCIAL = [
  { label: "Adalo on X", href: "https://twitter.com/AdaloHQ", d: "M17.8 3h3.1l-6.8 7.7L22 21h-6.2l-4.9-6.4L5.3 21H2.2l7.2-8.3L2 3h6.4l4.4 5.8Zm-1.1 16.2h1.7L7.4 4.7H5.6Z" },
  { label: "Adalo on Instagram", href: "https://www.instagram.com/AdaloHQ", d: "M12 7.3a4.7 4.7 0 1 0 0 9.4 4.7 4.7 0 0 0 0-9.4Zm0 7.7a3 3 0 1 1 0-6 3 3 0 0 1 0 6Zm6-7.9a1.1 1.1 0 1 1-2.2 0 1.1 1.1 0 0 1 2.2 0ZM12 4c2.6 0 2.9 0 4 .1 2.6.1 3.8 1.4 3.9 3.9.1 1 .1 1.4.1 4s0 2.9-.1 4c-.1 2.5-1.3 3.8-3.9 3.9-1 .1-1.4.1-4 .1s-2.9 0-4-.1C5.4 19.8 4.2 18.6 4.1 16 4 15 4 14.6 4 12s0-2.9.1-4C4.2 5.4 5.4 4.2 8 4.1 9.1 4 9.4 4 12 4Zm0-2C9.3 2 8.9 2 7.9 2.1 4.3 2.2 2.3 4.2 2.1 7.9 2 8.9 2 9.3 2 12s0 3.1.1 4.1c.2 3.6 2.2 5.6 5.8 5.8 1 .1 1.4.1 4.1.1s3.1 0 4.1-.1c3.6-.2 5.6-2.2 5.8-5.8.1-1 .1-1.4.1-4.1s0-3.1-.1-4.1c-.2-3.6-2.2-5.6-5.8-5.8C15.1 2 14.7 2 12 2Z" },
  { label: "Adalo on Facebook", href: "https://www.facebook.com/AdaloHQ", d: "M14 8.5V6.8c0-.8.2-1.3 1.4-1.3H17V2.3C16.6 2.2 15.6 2 14.4 2 11.9 2 10.5 3.5 10.5 6.3v2.2H8v3.3h2.5V22H14V11.8h2.7l.4-3.3Z" },
  { label: "Adalo on LinkedIn", href: "https://www.linkedin.com/company/adalohq", d: "M6.9 8.5H3.4V20h3.5ZM5.2 3a2 2 0 1 0 0 4 2 2 0 0 0 0-4Zm7.2 5.5H9V20h3.5v-5.7c0-1.5.3-3 2.2-3s1.9 1.8 1.9 3.1V20H20v-6.3c0-3.1-.7-5.5-4.3-5.5a3.8 3.8 0 0 0-3.4 1.9Z" },
  { label: "Adalo on YouTube", href: "https://www.youtube.com/c/Adalo", d: "M21.6 7.2a2.5 2.5 0 0 0-1.8-1.8C18.2 5 12 5 12 5s-6.2 0-7.8.4A2.5 2.5 0 0 0 2.4 7.2 26 26 0 0 0 2 12a26 26 0 0 0 .4 4.8 2.5 2.5 0 0 0 1.8 1.8C5.8 19 12 19 12 19s6.2 0 7.8-.4a2.5 2.5 0 0 0 1.8-1.8A26 26 0 0 0 22 12a26 26 0 0 0-.4-4.8ZM10 15V9l5.2 3Z" },
  { label: "Adalo on Reddit", href: "https://www.reddit.com/r/Adalo/", d: "M22 12.1a2.2 2.2 0 0 0-3.7-1.6 10.6 10.6 0 0 0-5.7-1.8l1-4.5 3.1.7a1.6 1.6 0 1 0 .2-1l-3.6-.8a.5.5 0 0 0-.6.4l-1.1 5.2a10.6 10.6 0 0 0-5.8 1.8A2.2 2.2 0 1 0 3.3 14a4 4 0 0 0 0 .6c0 3.3 3.9 6 8.7 6s8.7-2.7 8.7-6v-.6a2.2 2.2 0 0 0 1.3-1.9ZM7.3 13.6a1.5 1.5 0 1 1 1.5 1.5 1.5 1.5 0 0 1-1.5-1.5Zm8.6 4.1a5.6 5.6 0 0 1-3.9 1.2 5.6 5.6 0 0 1-3.9-1.2.4.4 0 0 1 .6-.6 4.9 4.9 0 0 0 3.3 1 4.9 4.9 0 0 0 3.3-1 .4.4 0 1 1 .6.6Zm-.7-2.6a1.5 1.5 0 1 1 1.5-1.5 1.5 1.5 0 0 1-1.5 1.5Z" },
];

const COLUMNS = [
  {
    title: "Community",
    links: [
      { label: "Latest topics", href: "/latest" },
      { label: "Categories", href: "/categories" },
      { label: "Users", href: "/u" },
      { label: "Badges", href: "/badges" },
      { label: "Forum guidelines", href: "/guidelines" },
    ],
  },
  {
    title: "Learn",
    links: [
      { label: "Help Documentation", href: "https://ada-help.adalo.com/" },
      { label: "Adalo App Academy", href: "https://appacademy.adalo.com/" },
      { label: "Hire an Adalo Expert", href: "https://www.adalo.com/experts/" },
      { label: "Component Development", href: "https://developers.adalo.com/docs/basics/introduction" },
      { label: "Blog", href: "https://www.adalo.com/blog/" },
    ],
  },
  {
    title: "Adalo",
    links: [
      { label: "adalo.com", href: "https://www.adalo.com/" },
      { label: "Adalo Studio", href: "https://studio.adalo.com" },
      { label: "Adalo Blue", href: "https://blue.adalo.com" },
      { label: "Adalo Status", href: "https://status.adalo.com/" },
      { label: "Submit a support ticket", href: "https://info.adalo.com/submit-a-support-ticket" },
    ],
  },
];

class AdaloFooter extends Component {
  @service router;
  @service siteSettings;

  get show() {
    const onHome = /^\/(\?.*)?$/.test(this.router.currentURL || "/");
    return onHome || this.args.outletArgs?.showFooter;
  }

  get logo() {
    return this.siteSettings.site_logo_url;
  }

  get logoDark() {
    return this.siteSettings.site_logo_dark_url || this.siteSettings.site_logo_url;
  }

  get year() {
    return new Date().getFullYear();
  }

  <template>
    {{#if this.show}}
      <footer class="adalo-foot">
        <div class="adalo-foot__in">
          <div class="adalo-foot__brand">
            {{#if this.logo}}
              <img class="adalo-foot__logo --day" src={{this.logo}} alt="Adalo" />
              <img class="adalo-foot__logo --night" src={{this.logoDark}} alt="Adalo" />
            {{/if}}
            <p>The community for people who build apps with Adalo. Ask, answer, and share what you ship.</p>
            <div class="adalo-foot__soc">
              {{#each SOCIAL as |s|}}
                <a href={{s.href}} aria-label={{s.label}} title={{s.label}} rel="noopener noreferrer" target="_blank">
                  <svg viewBox="0 0 24 24" aria-hidden="true"><path d={{s.d}} /></svg>
                </a>
              {{/each}}
            </div>
          </div>
          {{#each COLUMNS as |c|}}
            <nav class="adalo-foot__col" aria-label={{c.title}}>
              <h4>{{c.title}}</h4>
              {{#each c.links as |l|}}<a href={{l.href}}>{{l.label}}</a>{{/each}}
            </nav>
          {{/each}}
        </div>
        <div class="adalo-foot__legal">
          <span>© {{this.year}} Adalo, Inc.</span>
          <span class="adalo-foot__sp"></span>
          <a href="https://www.adalo.com/privacy-policy/">Privacy Policy &amp; Terms</a>
          <a href="/guidelines">Forum guidelines</a>
          <a href="https://status.adalo.com/">Adalo Status</a>
        </div>
      </footer>
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  api.renderInOutlet("above-footer", AdaloFooter);
});
