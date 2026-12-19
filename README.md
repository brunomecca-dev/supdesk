# Guia de Compilação e Execução — SupDesk (Windows)

Este documento descreve o ambiente configurado e o fluxo completo para compilar o backend em Rust, gerar a ponte FFI (`flutter_rust_bridge`) e executar a interface desktop em Flutter no Windows.

---

## 1. Pré-requisitos e Caminhos do Ambiente

* **Repositório:** `C:\dev\supdesk`
* **Gerenciador de dependências C/C++ (`vcpkg`):** `C:\dev\vcpkg` (triplet `x64-windows-static`)
* **Compilador C++ / Linker:** Visual Studio 2026 Build Tools (`Visual Studio 18 2026` / MSVC)
* **Rust Toolchain:** Rust `1.75`+ com `flutter_rust_bridge_codegen` versão `1.80.1` (`--features "uuid" --locked`)
* **Flutter SDK:** Flutter `3.22.3` (Dart `3.4.4`) instalado em `C:\dev\flutter_3.22.3\flutter`
* **Python:** Python 3 com `build.py`

---

## 2. Ajustes Aplicados no Ambiente e no Projeto

Para compatibilizar o código-fonte com o Flutter `3.22.3` e o Visual Studio 2026, foram aplicadas as seguintes configurações:

1. **Dependência `extended_text` (`flutter/pubspec.yaml`):**
   * Ajustada de `14.0.0` para `13.0.0` para compatibilidade com o Dart `3.4.4` do Flutter `3.22.3`.
2. **Gerador CMake do Flutter `3.22.3` (`visual_studio.dart`):**
   * Substituído `Visual Studio 16 2019` por `Visual Studio 18 2026` em `C:\dev\flutter_3.22.3\flutter\packages\flutter_tools\lib\src\windows\visual_studio.dart` (com limpeza de `flutter_tools.snapshot`) para o CMake localizar o Visual Studio 2026 instalado.
3. **Empacotamento opcional (`build.py`):**
   * Protegida a cópia de `target/release/deps/dylib_virtual_display.dll` com `if os.path.exists(...)` para não interromper o script quando o driver de monitor virtual não estiver presente.

---

## 3. Como Executar o Binário Já Compilado

Se você não alterou o código-fonte e quer apenas abrir a aplicação:

```powershell
Start-Process "C:\dev\supdesk\flutter\build\windows\x64\runner\Release\rustdesk.exe"