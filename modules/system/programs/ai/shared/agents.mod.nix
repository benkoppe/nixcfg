{ lib, ... }:
let
  inherit (lib) mkOption types;

  collectionOptions =
    {
      what,
      entry,
      found,
    }:
    {
      entries = mkOption {
        type = types.attrsOf types.path;
        default = { };
        description = "Individual ${what} by name. Each value is ${entry}.";
      };
      sources = mkOption {
        type = types.listOf types.path;
        default = [ ];
        description = "Directories of ${what}. ${found}";
      };
      final = mkOption {
        type = types.attrsOf types.path;
        readOnly = true;
        description = "All ${what} after combining `sources` and `entries` (entries win).";
      };
    };

  skillsIn =
    dir:
    lib.mapAttrs (name: _: "${dir}/${name}") (
      lib.filterAttrs (name: type: type == "directory" && builtins.pathExists "${dir}/${name}/SKILL.md") (
        builtins.readDir dir
      )
    );

  subagentsIn =
    dir:
    lib.mapAttrs' (file: _: lib.nameValuePair (lib.removeSuffix ".md" file) "${dir}/${file}") (
      lib.filterAttrs (file: type: type == "regular" && lib.hasSuffix ".md" file) (builtins.readDir dir)
    );

  collect = discover: cfg: lib.foldl' (acc: dir: acc // discover dir) { } cfg.sources // cfg.entries;
in
{
  flake.modules.hjem.agents =
    { config, ... }:
    let
      cfg = config.agents;
    in
    {
      key = "nixcfg#hjem.agents";

      options.agents.skills = collectionOptions {
        what = "skills";
        entry = "a directory containing SKILL.md";
        found = "Every subdirectory containing SKILL.md becomes a skill.";
      };

      options.agents.subagents = collectionOptions {
        what = "subagents";
        entry = "a Markdown file with name and description frontmatter";
        found = "Every `*.md` file becomes a subagent named after the file.";
      };

      config = {
        agents.skills.final = collect skillsIn cfg.skills;
        agents.subagents.final = collect subagentsIn cfg.subagents;

        # One link per skill, so the directory stays writable.
        files = lib.mapAttrs' (
          name: source: lib.nameValuePair ".agents/skills/${name}" { inherit source; }
        ) cfg.skills.final;
      };
    };
}
