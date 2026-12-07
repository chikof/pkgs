{
  lib,
  fetchurl,
  appimageTools,
  maintainers,
}: let
  pname = "wooting-bg-service";
  # Beta release that pairs with Wootility 5.5 (App Linking, OBS/Discord integrations). The API has
  # no version list and no metadata page, only this installer redirect, so the attr is excluded from
  # nix-update in scripts/list.sh and version and hash are bumped by hand:
  #   curl -sL 'https://api.wooting.io/public/bg-service/download-installer?target=linux' -o app.AppImage
  #   nix hash file app.AppImage
  version = "0.6.2-beta.0";
  src = fetchurl {
    url = "https://api.wooting.io/public/bg-service/download-installer?target=linux&version=${version}";
    hash = "sha256-PPv6roxnEcvAeb/+GaVJ8w3bOBpug+ihZ850pDcjW+8=";
  };
  contents = appimageTools.extract {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    # The download URL is a versioned installer behind a redirect and the API exposes no version list,
    # so nix-update cannot follow it; scripts/list.sh excludes this attr from the update matrix.

    extraInstallCommands = ''
      install -Dm444 "${contents}/usr/share/applications/Wooting Background Service.desktop" \
        $out/share/applications/wooting-bg-service.desktop
      cp -r ${contents}/usr/share/icons $out/share/icons
    '';

    meta = {
      description = "Wooting Background Service for Wootility (App Linking, integrations, status light)";
      homepage = "https://wooting.io/wootility";
      license = lib.licenses.unfree;
      maintainers = [maintainers.chiko];
      mainProgram = pname;
      platforms = ["x86_64-linux"];
    };
  }
