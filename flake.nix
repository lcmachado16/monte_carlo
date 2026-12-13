{
  description = "Ambiente reprodutível para TF de Desempenho - Monte Carlo";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      rEnv = pkgs.rWrapper.override {
        packages = with pkgs.rPackages; [
          rmarkdown
          knitr
          tidyverse
          ggplot2
          dplyr
        ];
      };

      texEnv = pkgs.texliveSmall.withPackages (ps: with ps; [
        scheme-medium
        # Compilação local do relatório ACM e dos slides do INF.
        latexmk
        collection-latexextra
        collection-publishers
        collection-pictures
        collection-langportuguese
        collection-fontsrecommended
        libertine
        inconsolata
        newtx
        tex-gyre
        wrapfig
        ulem
        capt-of
        beamer
        newunicodechar
      ]);
    in {
      devShells.${system}.default = pkgs.mkShell {
        buildInputs = [
          pkgs.gcc
          pkgs.gnumake
          pkgs.gnutar
          pkgs.bash
          rEnv
          pkgs.pandoc
          texEnv
          pkgs.emacs-nox   # para os cadernos Org da entrega 02
        ];

        shellHook = ''
          echo "Ambiente Nix carregado para o TF de Desempenho."
          echo "Compilador C++: $(g++ --version | head -n 1)"
          echo "R com tidyverse e rmarkdown prontos para uso."
        '';
      };
    };
}