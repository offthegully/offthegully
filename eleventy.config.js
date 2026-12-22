// 11ty builds the static pages from ./src into ./site (the nginx root).
// site/assets/ is hand-maintained and app directories (site/<dir>/route.conf)
// are never written to; see scripts/build.sh.

const byNewest = (a, b) => b.date - a.date;
const IMAGES = "png,jpg,jpeg,gif,webp,avif,svg";

export default function (eleventyConfig) {
  // `draft: true` pages show up in `npm run dev` but are not built for deploy.
  eleventyConfig.addPreprocessor("drafts", "*", (data) => {
    if (data.draft && process.env.ELEVENTY_RUN_MODE === "build") return false;
  });

  eleventyConfig.addCollection("posts", (api) =>
    api.getFilteredByGlob("src/blog/**/*.md").sort(byNewest));
  eleventyConfig.addCollection("projects", (api) =>
    api.getFilteredByGlob("src/projects/**/*.md").sort(byNewest));

  // Images kept next to a post (src/blog/<slug>/cover.jpg) land beside its page.
  eleventyConfig.addPassthroughCopy(`src/{blog,projects}/**/*.{${IMAGES}}`);

  eleventyConfig.addFilter("readableDate", (date) =>
    new Date(date).toLocaleDateString("en-US", {
      year: "numeric", month: "long", day: "numeric", timeZone: "UTC",
    }));
  eleventyConfig.addFilter("isoDate", (date) => new Date(date).toISOString().slice(0, 10));

  return {
    dir: { input: "src", output: "site", includes: "_includes", data: "_data" },
    // Posts are plain markdown: `{{` in code samples is left alone.
    markdownTemplateEngine: false,
    htmlTemplateEngine: "njk",
  };
}
