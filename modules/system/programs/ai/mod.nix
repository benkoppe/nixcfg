{ self, inputs, ... }:
{
  flake.modules.hjem.ai = {
    imports = with self.modules.hjem; [
      opencode
      pi
      codex
      claude-code
      antigravity
      plannotator
    ];

    agents.skills.sources = [ "${inputs.pstack}/pstack/skills" ];
    agents.subagents.sources = [ "${inputs.pstack}/pstack/agents" ];

    agents.skills.entries.iterative-plan-critic = ./shared/skills/iterative-plan-critic;
  };
}
