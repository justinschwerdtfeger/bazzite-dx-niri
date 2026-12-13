reduce ["gnome", "gnome-nvidia", "kde", "kde-nvidia"][] as $variant (.;
  .transports.docker["\($registry)/\($prefix)-\($variant)"] = [{
    type: "sigstoreSigned",
    keyPath: "/etc/pki/containers/bazzite-dx-niri.pub",
    signedIdentity: {type: "matchRepository"}
  }]
)
