{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  nodejs_26,
  versionCheckHook,
}:

# Built from the published npm tarball rather than the monorepo: it ships the
# bundled server and page, and its pi-env dependency ships the prebuilt daemons
# that upstream otherwise cross-compiles for every system.
buildNpmPackage.override { nodejs = nodejs_26; } (finalAttrs: {
  pname = "pi-roam";
  version = "1.12.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/@earendil-works/pi-roam/-/pi-roam-${finalAttrs.version}.tgz";
    hash = "sha256-7aWfGyna5BajnbnWznU++AwWNsuHEqBeXFJM43beKkE=";
  };

  npmDepsHash = "sha256-IA8ICKpd2eLRImrfvUgrXt+0d2CEdup8qv3w4nCUDSA=";

  # The tarball has no lockfile. To update, bump the version, then in the
  # unpacked tarball apply the same jq filter to package.json, run
  # `npm install --package-lock-only --ignore-scripts` and copy the lock here.
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.tmp
    mv package.json.tmp package.json
    cp ${./package-lock.json} package-lock.json
  '';

  dontNpmBuild = true;
  npmFlags = [ "--ignore-scripts" ];

  # Static binaries for other systems too, deployed to remote SSH hosts.
  dontStrip = true;

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  meta = {
    description = "Shared, self-hosted space for Pi agents and apps";
    homepage = "https://pi.dev/roam";
    license = lib.licenses.mit;
    mainProgram = "pi-roam";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
