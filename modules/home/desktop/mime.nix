_: {
  flake.modules.homeManager.mime = {lib, ...}: let
    mkAssocs = desktop: types: lib.genAttrs types (_: desktop);
  in {
    xdg = {
      userDirs = {
        enable = true;
        createDirectories = true;
      };
      mime.enable = true;
      mimeApps = {
        enable = true;
        defaultApplications = lib.mergeAttrsList [
          {"inode/directory" = "thunar.desktop";}
          (mkAssocs "brave-origin.desktop" [
            "text/html"
            "application/xhtml+xml"
            "x-scheme-handler/http"
            "x-scheme-handler/https"
            "x-scheme-handler/about"
            "x-scheme-handler/unknown"
          ])
          (mkAssocs "org.gnome.Loupe.desktop" [
            "image/png"
            "image/jpeg"
            "image/gif"
            "image/webp"
            "image/bmp"
            "image/tiff"
            "image/svg+xml"
            "image/heif"
            "image/heic"
            "image/avif"
            "image/jxl"
            "image/x-icon"
          ])
          (mkAssocs "org.gnome.Papers.desktop" [
            "application/pdf"
            "application/postscript"
            "application/epub+zip"
            "image/vnd.djvu"
          ])
          (mkAssocs "org.gnome.FileRoller.desktop" [
            "application/zip"
            "application/x-tar"
            "application/gzip"
            "application/x-compressed-tar"
            "application/x-bzip2"
            "application/x-bzip-compressed-tar"
            "application/x-xz"
            "application/x-xz-compressed-tar"
            "application/x-7z-compressed"
            "application/vnd.rar"
            "application/x-rar-compressed"
          ])
          (mkAssocs "org.kde.haruna.desktop" [
            "video/mp4"
            "video/x-matroska"
            "video/webm"
            "video/quicktime"
            "video/x-msvideo"
            "video/mpeg"
            "video/x-flv"
            "video/3gpp"
            "video/ogg"
            "audio/mpeg"
            "audio/flac"
            "audio/wav"
            "audio/x-wav"
            "audio/ogg"
            "audio/aac"
            "audio/mp4"
            "audio/x-m4a"
            "audio/opus"
          ])
        ];
      };
    };
  };
}
