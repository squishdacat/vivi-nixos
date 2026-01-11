# In your derivation.nix
{
  pkgs ? import <nixpkgs> { },
}:

pkgs.stdenv.mkDerivation {
  name = "vivi";
  src = ./vivi-3.10.3.deb;
  nativeBuildInputs = [ pkgs.dpkg ]; # Needed to unpack .deb
  buildInputs = with pkgs; [
    glibc
    autoPatchelfHook
    libx11
    libgcc
    libudev-zero
    at-spi2-atk
    libdrm
    libnss_nis
    cups
    gtk3
    libxcomposite
    libxdamage
    libxfixes
    libxrandr
    libgbm
    libxkbcommon
    musl
    nss
    gmime3
    libpulseaudio
    libxtst
    alsa-lib
    libGL
    stdenv.cc.cc.lib
    makeWrapper
  ]; # For patching
  unpackPhase = "true";
  installPhase = ''
    # Create a temporary directory for extraction
    mkdir -p /tmp/unpack_vivi

    # Extract using the improved command to ignore permissions
    dpkg-deb --fsys-tarfile $src | tar -x -C /tmp/unpack_vivi --no-same-owner

    # Define the path to the real binary within the temp directory
    local chrome_binary="/tmp/unpack_vivi/lib/vivi/vivi"

    # --- Use patchelf on the binary in the temp directory ---
    echo "Patching dynamic linker for $chrome_binary"
    patchelf --set-interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" "$chrome_binary" || true

    # --- Move everything from the temp directory into the final output $out ---
    mv /tmp/unpack_vivi/* $out

    # --- Source makeWrapper setup hook to make 'wrapProgram' available ---
    source ${pkgs.makeWrapper}/nix-support/setup-hook

    # Use makeWrapper to create the wrapper script in $out/bin/vivi
    wrapProgram $out/bin/vivi \
      --prefix LD_LIBRARY_PATH : ${
        pkgs.lib.makeLibraryPath [
          pkgs.libGL
          pkgs.alsa-lib
        ]
      } \
      --prefix PATH : "$out/bin"

    # Patch the desktop file paths using substituteInPlace
    substituteInPlace $out/share/applications/vivi.desktop \
      --replace "Exec=/usr/bin/vivi" "Exec=$out/bin/vivi" \
      --replace "Icon=/usr/share/icons/hicolor/..." "Icon=$out/share/icons/hicolor/..."
  '';

  meta = {
    description = "Vivi Application";
    license = pkgs.lib.licenses.unfree;
    platforms = pkgs.lib.platforms.linux;
  };
}
