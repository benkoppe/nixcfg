{
  codex = {
    switches = [
      "--dangerously-bypass-approvals-and-sandbox"
      "--yolo"
      "--approve-for-me"
      "--search"
      "--oss"
      "--no-alt-screen"
      "--strict-config"
    ];
    options = [
      "-m"
      "--model"
      "-s"
      "--sandbox"
      "-a"
      "--ask-for-approval"
      "-p"
      "--profile"
      "-c"
      "--config"
      "--enable"
      "--disable"
      "--add-dir"
      "--local-provider"
    ];
    dropSwitches = [
      "--no-daemon"
      "--last"
      "--all"
      "--include-non-interactive"
      "--worktree"
      "--dangerously-bypass-hook-trust"
    ];
    dropOptions = [
      "-C"
      "--cd"
    ];
    dropMany = [
      "-i"
      "--image"
    ];
  };
  agy = {
    switches = [
      "--dangerously-skip-permissions"
      "--sandbox"
      "--remote-agent"
    ];
    options = [
      "--mode"
      "--model"
      "--effort"
      "--agent"
      "--project"
      "--add-dir"
      "--settings"
    ];
    dropSwitches = [
      "--continue"
      "-c"
      "--new-project"
      "--remote-control"
    ];
    dropOptions = [
      "--gemini_dir"
      "--conversation"
      "--resume"
      "-r"
      "--log-file"
      "--prompt-interactive"
      "-i"
    ];
    dropMany = [ ];
  };
}
