{
  config,
  lib,
  pkgs,
  ...
}:

{
  programs.mpv = {
    enable = true;
    config = {
      vo = "gpu-next";
      gpu-api = "vulkan";
      gpu-context = "waylandvk";
      target-colorspace-hint = true;
      fullscreen = true;
      profile = "high-quality";
    };
    profiles = {
      SDR = {
        profile-cond = ''p["video-params/primaries"] == "bt.709"'';
        profile-desc = "set the colorspace to BT.709 for SDR content";
        target-prim = "bt.709";
        target-gamut = "bt.709";
      };
      HDR = {
        profile-cond = ''p["video-params/primaries"] == "bt.2020"'';
        profile-desc = "set the colorspace to BT.2020 for HDR content";
        target-prim = "bt.2020";
        vf = "format:dolbyvision=no:hdr10plus=no";
        hdr-compute-peak = true;
        hdr-peak-percentile = 99.8;
        hdr-peak-decay-rate = 20;
        hdr-contrast-recovery = 0.5;
        target-peak = 100;
        tone-mapping = "spline";
        tone-mapping-param = 0;
        target-trc = "gamma2.2";
        target-contrast = 2500;
      };
    };
  };
}
