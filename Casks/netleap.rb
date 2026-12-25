# Homebrew cask template for the netleap-org/homebrew-tap repository. `publish.sh cask <tag>` fills it in from that
# release's manifest, so the cask points at the same package as the website and the in-app updater
cask "netleap" do
  version "0.3.10"
  sha256 "8514640878084aaf5291b6c46a910e2f9c1f5aced2be8960e410cfda7bc53142"

  url "https://downloads.netleap.org/netleap/macos/v0.3.10/NetLeap-#{version}.pkg"
  name "Netleap"
  desc "Private network client"
  homepage "https://netleap.org/"

  livecheck do
    url "https://downloads.netleap.org/netleap/latest/macos.json"
    strategy :json do |json|
      json["version"]
    end
  end

  # The app updates itself from the same manifest; brew upgrade leaves it alone unless --greedy
  auto_updates true
  depends_on macos: :sonoma

  pkg "NetLeap-#{version}.pkg"

  # shortcut: brew upgrade --greedy quits the app here before the new pkg's preinstall runs, so the app stays closed
  # after that upgrade; the in-app updater reopens it. Revisit if Homebrew upgrades become a common path
  uninstall quit:    "com.netleap.org.sdwan",
            signal:  ["TERM", "com.netleap.org.sdwan"],
            pkgutil: "com.netleap.org.sdwan.pkg",
            script:  {
              executable: "/bin/sh",
              args:       [
                "-c",
                "target='/Applications/NetLeap.app/Contents/MacOS/netleap-cli'; " \
                "link='/usr/local/bin/netleap'; " \
                "if [ -L \"$link\" ] && [ \"$(readlink \"$link\")\" = \"$target\" ]; then rm -f \"$link\"; fi",
              ],
              sudo:       true,
            },
            delete:  "/Applications/NetLeap.app"

  # The device key and the keychain token must go together: removing only one makes the next launch register a new
  # device while still signed in. Each signed-in account has its own keychain item under the same service.
  # Preferences go through defaults: cfprefsd still caches them after the app quits and writes the trashed file back
  zap script: {
        executable: "/bin/sh",
        args:       [
          "-c",
          "while security delete-generic-password -s com.netleap.sdwan >/dev/null 2>&1; do :; done; " \
          "defaults delete com.netleap.org.sdwan >/dev/null 2>&1; exit 0",
        ],
      },
      trash:  [
        "~/Library/Application Support/com.netleap.org.sdwan",
        "~/Library/Caches/com.netleap.org.sdwan",
        "~/Library/HTTPStorages/com.netleap.org.sdwan",
        "~/Library/Logs/Netleap",
        "~/Library/Preferences/com.netleap.org.sdwan.plist",
      ]

  caveats <<~EOS
    Netleap's network extension is removed by macOS on the next restart; check with
      systemextensionsctl list
    The VPN configuration stays in System Settings > VPN until you delete it there.
  EOS
end
