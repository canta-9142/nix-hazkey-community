# nix-hazkey-community

Hazkey Community v0.2.51 を
`x86_64-linux` と `aarch64-linux` 向けにパッケージした Nix flake です。
変換サーバ、設定 GUI、Fcitx 5 アドオン、IBus エンジンをソースからビルドし、
辞書と llama.cpp の共有ライブラリには上流の Debian リリースを使用します。
[上流リリース](https://github.com/presire/hazkey-community/releases/tag/v0.2.51-community)

## インストール

利用側の `flake.nix` に入力を追加します。以下は利用側も `nixos-unstable` を使う場合の例です。

```nix
{
  inputs.nix-hazkey-community.url = "github:canta-9142/nix-hazkey-community";
  inputs.nix-hazkey-community.inputs.nixpkgs.follows = "nixpkgs";
}
```

NixOS 構成の `modules` に次を追加します。`inputs` は利用側の
`outputs` の引数です。

```nix
[
  inputs.nix-hazkey-community.nixosModules.hazkey-community
  {
    services.hazkey-community.enable = true;
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
    };
  }
]
```

Home Manager では、同じ設定を Home Manager 側に置き、
`inputs.nix-hazkey-community.homeModules.hazkey-community` を読み込みます。
NixOS で IBus を使用する場合は `type = "ibus";` に変更します。

モジュールは変換サーバを systemd ユーザーサービスとして登録し、
選択した入力メソッドにアドオンを追加します。構成を適用したら
`fcitx5-configtool` または IBus の設定で Hazkey Community を追加してください。
ニューラル変換モデルは `hazkey-community-settings` の「AI」タブから管理できます。

設定 GUI や入力メソッドの追加を個別に管理する場合は、
`services.hazkey-community.installHazkeySettings`、
`services.hazkey-community.installFcitx5Addon`、
または NixOS の `services.hazkey-community.installIBusEngine` を無効にできます。

## Vulkan

既定では CPU バックエンドを使います。NixOS で Vulkan を有効にする場合は、
モジュールを追加する設定で変換サーバのパッケージを上書きします。

```nix
{ pkgs, ... }:
{
  services.hazkey-community.server.package =
    inputs.nix-hazkey-community.packages.${pkgs.stdenv.hostPlatform.system}.hazkey-community-server.override {
      enableVulkan = true;
    };
}
```

## パッケージ

このリポジトリのルートで `nix build "path:$PWD"` を実行すると、変換サーバ、設定 GUI、
Fcitx 5 アドオンが入った既定のパッケージをビルドできます。
各パッケージは個別にも指定できます。

| flake 出力 | 内容 |
| --- | --- |
| `hazkey-community-server` | 変換サーバ |
| `hazkey-community-settings` | 設定 GUI |
| `fcitx5-hazkey-community` | Fcitx 5 アドオン |
| `ibus-hazkey-community` | IBus エンジン |
| `dictionary` | 変換辞書と共有データ |

各出力の `share/doc/hazkey-community/build-info.json` に、上流のバージョンとコミット、対象システムを記録しています。
辞書と llama.cpp の取得元である Debian リリース資産のファイル名と SHA-256（SRI 形式）も確認できます。

パッケージ構成とモジュールは aster-void/nix-hazkey を参考にしています。
[参考リポジトリ](https://github.com/aster-void/nix-hazkey)

## ライセンス

ルートの `LICENSE`（The Unlicense）は、このリポジトリ独自の Nix パッケージ定義、
モジュール、ビルド用の変更に適用されます。

Hazkey Community 本体には上流の MIT ライセンスが適用されます。各パッケージ出力の
`share/licenses/hazkey-community/` に、上流の著作権表示と許諾文を含む `LICENSE` および
同梱する第三者コンポーネントのライセンス文書を収録しています。
[Hazkey Community の LICENSE](https://github.com/presire/hazkey-community/blob/v0.2.51-community/LICENSE)
