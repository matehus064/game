#!/usr/bin/env bash
# Exporta o jogo para executáveis usando o Godot em modo headless.
#
# Uso:
#   ./build.sh              # compila Linux (padrão)
#   ./build.sh windows      # compila para Windows (.exe)
#   ./build.sh web          # compila para navegador
#   ./build.sh all          # compila todos
#   ./build.sh linux run    # compila e já abre o jogo (só Linux)
#
# Se o Godot não estiver no PATH, aponte para ele:
#   GODOT=/caminho/para/Godot_v4.3-stable_linux.x86_64 ./build.sh
#
# Requisito: os "export templates" da MESMA versão do Godot instalados
# (Godot > Editor > Gerenciar Templates de Exportação).
# Os executáveis saem na pasta build/.

set -euo pipefail

cd "$(dirname "$0")"

TARGET="${1:-linux}"
RUN_AFTER="${2:-}"
NAME="parkour-game"

# --- Localiza o Godot ---------------------------------------------------
find_godot() {
	if [[ -n "${GODOT:-}" ]]; then
		echo "$GODOT"
		return
	fi
	local candidate
	for candidate in godot4 godot Godot godot-headless; do
		if command -v "$candidate" >/dev/null 2>&1; then
			command -v "$candidate"
			return
		fi
	done
	return 1
}

if ! GODOT_BIN="$(find_godot)"; then
	echo "Erro: não encontrei o Godot." >&2
	echo "Instale o Godot 4.3+ e coloque no PATH, ou rode:" >&2
	echo "  GODOT=/caminho/para/godot ./build.sh $TARGET" >&2
	exit 1
fi

echo "Usando Godot: $GODOT_BIN"
"$GODOT_BIN" --version || true

# --- Exportação ---------------------------------------------------------
# Gera o cache de importação (.godot/) na primeira vez. Se a sua versão do
# Godot não aceitar a flag, o build segue normalmente.
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true

export_target() {
	local preset="$1" out="$2"
	mkdir -p "$(dirname "$out")"
	echo ">> Exportando '$preset' -> $out"
	if ! "$GODOT_BIN" --headless --path . --export-release "$preset" "$out"; then
		echo "Falha ao exportar '$preset'." >&2
		echo "Confira se os export templates da mesma versão do Godot estão instalados." >&2
		exit 1
	fi
	echo "   ok: $out"
}

case "$TARGET" in
	linux)
		export_target "Linux" "build/linux/$NAME.x86_64"
		chmod +x "build/linux/$NAME.x86_64"
		;;
	windows)
		export_target "Windows" "build/windows/$NAME.exe"
		;;
	web)
		export_target "Web" "build/web/index.html"
		echo "   Para testar: cd build/web && python3 -m http.server 8000"
		;;
	all)
		export_target "Linux" "build/linux/$NAME.x86_64"
		chmod +x "build/linux/$NAME.x86_64"
		export_target "Windows" "build/windows/$NAME.exe"
		export_target "Web" "build/web/index.html"
		;;
	*)
		echo "Alvo desconhecido: '$TARGET' (use linux, windows, web ou all)" >&2
		exit 1
		;;
esac

echo "Pronto. Arquivos em: $(pwd)/build"

if [[ "$RUN_AFTER" == "run" && "$TARGET" == "linux" ]]; then
	exec "build/linux/$NAME.x86_64"
fi
