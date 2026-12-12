cask "work-timer" do
  version "0.1.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/pradprat/work-timer/releases/download/v#{version}/WorkTimer-#{version}.zip"
  name "Work Timer"
  desc "Menu bar countdown and activity count for Upwork's 10-minute blocks"
  homepage "https://github.com/pradprat/work-timer"

  depends_on macos: :sequoia

  app "WorkTimer.app"

  # The app is ad-hoc signed, not notarised: clear quarantine so it opens.
  postflight_steps do
    run "/usr/bin/xattr",
        args:           ["-dr", "com.apple.quarantine", "{{appdir}}/WorkTimer.app"],
        writable_paths: ["{{appdir}}/WorkTimer.app"],
        must_succeed:   false
  end

  uninstall quit: "io.github.pradprat.worktimer"

  zap trash: "~/Library/Preferences/io.github.pradprat.worktimer.plist"
end
