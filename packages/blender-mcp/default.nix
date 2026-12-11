# Blender Lab's official MCP server (stdio) plus its Blender add-on (passthru.addon).
# Not on PyPI or in nixpkgs; projects.blender.org 403s web fetches but serves git.
{
  lib,
  fetchgit,
  python3Packages,
  runCommand,
}:
let
  version = "1.0.3";

  src = fetchgit {
    url = "https://projects.blender.org/lab/blender_mcp.git";
    rev = "refs/tags/v${version}";
    hash = "sha256-pYeByO4Oi5eyynsJhGVd1vBWXHvhGn+Y5LGit6Kazlw=";
  };

  # Laid out as a Blender "System" extensions repo: <dir>/system/<extension id>.
  addon = runCommand "blender-mcp-addon-${version}" { } ''
    mkdir -p $out/system
    cp -r ${src}/addon/blender_mcp_addon $out/system/mcp
  '';
in
python3Packages.buildPythonApplication {
  pname = "blender-mcp";
  inherit version src;
  pyproject = true;

  sourceRoot = "${src.name}/mcp";

  build-system = [ python3Packages.setuptools ];

  dependencies = with python3Packages; [
    docutils
    mcp_1 # upstream pins mcp<2: it imports mcp.server.fastmcp, renamed in 2.x
    pyyaml
  ];

  pythonImportsCheck = [ "blmcp" ];

  passthru = { inherit addon; };

  meta = {
    description = "Official Blender MCP server (talks to the Blender add-on over TCP :9876)";
    homepage = "https://www.blender.org/lab/mcp-server/";
    license = lib.licenses.gpl3Plus;
    mainProgram = "blender-mcp";
  };
}
