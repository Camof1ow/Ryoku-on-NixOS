final: prev: {
  quickshell = prev.quickshell.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      (prev.fetchurl {
        url = "https://github.com/quickshell-mirror/quickshell/commit/851ab0eac6bdfa9201a1a50e7bc3a6d29af25949.patch";
        hash = "sha256-g+8NQeFyGK9v76cPM9ogkMSfLH0SGPOyREFkTf6MJ7I=";
      })
      # 출력 핫플러그 때 Qt::endPropertyUpdateGroup()에서 나던 세그폴트를 막는다.
      ./quickshell-windowset-no-update-group.patch
    ];
  });
}
