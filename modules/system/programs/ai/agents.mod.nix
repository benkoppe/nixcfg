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
      targets = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "Directories, relative to home, that every one of the ${what} is linked into.";
      };
      final = mkOption {
        type = types.attrsOf types.path;
        readOnly = true;
        description = "All ${what} after combining `sources` and `entries` (entries win).";
      };
    };

  # Every subdirectory of `dir` that contains a SKILL.md, as name -> path.
  skillsIn =
    dir:
    lib.mapAttrs (name: _: "${dir}/${name}") (
      lib.filterAttrs (name: type: type == "directory" && builtins.pathExists "${dir}/${name}/SKILL.md") (
        builtins.readDir dir
      )
    );

  # Every `<name>.md` file in `dir`, as name -> path.
  subagentsIn =
    dir:
    lib.mapAttrs' (file: _: lib.nameValuePair (lib.removeSuffix ".md" file) "${dir}/${file}") (
      lib.filterAttrs (file: type: type == "regular" && lib.hasSuffix ".md" file) (builtins.readDir dir)
    );

  collect = discover: cfg: lib.foldl' (acc: dir: acc // discover dir) { } cfg.sources // cfg.entries;

  # One link per entry, so the target directories stay writable.
  links =
    linkName: cfg:
    lib.listToAttrs (
      lib.concatMap (
        target:
        lib.mapAttrsToList (
          name: path: lib.nameValuePair "${target}/${linkName name}" { source = path; }
        ) cfg.final
      ) (lib.unique cfg.targets)
    );
in
{
  flake.modules.hjem.agents =
    { config, ... }:
    let
      cfg = config.agents;
    in
    {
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

        agents.skills.targets = [ ".agents/skills" ];

        files = links (name: name) cfg.skills // links (name: "${name}.md") cfg.subagents;
      };
    };
}
