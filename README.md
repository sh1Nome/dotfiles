# dotfiles

Linux と Windows で使う設定ファイルを管理しています。

## 方針

必要になったものを追加し、使わなくなったものを削除します。  
Linux と Windows のどちらでも、Neovim と VS Code で同じように開発できることを重視しています。  
操作は主にキーボードで行い、マウスは補助的に使う方針です。  
Neovim のキーマップでは leader キーに続けて使うキーを1文字に制限しています。  
例外として、zk コマンドには `<leader>z` をプレフィックスとして使っています。

## 前提

* Git
* chezmoi
* mise
* Noto Sans Mono CJK
* Alacritty
* MSYS2（Windows の場合）
* make（Windows では MSYS2 の ucrt64/mingw-w64-ucrt-x86_64-make を使用）

## セットアップ

1. `chezmoi init git@github.com:sh1Nome/dotfiles.git`
    * https の場合は `chezmoi init https://github.com/sh1Nome/dotfiles.git`
1. `chezmoi -v apply`
1. `mise install`
1. `make install-*` で必要なツールを導入する
    * 利用可能なターゲットの一覧は `make help` で確認する
    * Windows では `make` の代わりに `mingw32-make` を使う

## スキルの管理

自作スキルは1スキルにつき以下の3ファイルで管理します。

| パス | 役割 |
|------|------|
| `.chezmoitemplates/skills/<name>/SKILL.md` | スキル本体（フロントマター付き） |
| `dot_claude/exact_skills/<name>/SKILL.md.tmpl` | `~/.claude/skills/` 向けテンプレート参照 |
| `dot_agents/exact_skills/<name>/SKILL.md.tmpl` | `~/.agents/skills/` 向けテンプレート参照 |

参照用の `.tmpl` ファイルには以下の1行だけを書きます。

```text
{{- template "skills/<name>/SKILL.md" . -}}
```

外部スキルは `.chezmoiexternal.toml.tmpl` で管理します。

## sbx の kit

プロジェクトのディレクトリで `sbx env run` を実行すると、`~/.sbxenv.yaml` の個人設定を使って Codex が起動します。

```sh
sbx env run
```

プロジェクト直下の `sbxenv.yaml` は個人設定とマージされます。

`sbx run` で複数の kit を直接使うには、`--kit` を繰り返し指定します。

```sh
sbx run codex \
  --kit ~/.config/sbx/kits/git-personal \
  --kit ~/.config/sbx/kits/codex-personal \
  --kit ~/.config/sbx/kits/crit \
  --kit ~/.config/sbx/kits/tgrep \
  --kit sbx/codex-sessions \
  --kit sbx/playwright .
```

### よく使う公開 Kit

- `sbx/playwright` は Playwright と Chromium を追加します。
- `sbx/codex-sessions` は Codex のセッションを Sandbox 名ごとにホストへ保存します。
- `sbx/gitlab` は `glab` と GitLab API 用の認証を追加します。

### オンプレミス GitLab

GitLab 側で `read_api` スコープのトークンを作り、ホストのシークレットに登録します。

```sh
sbx secret set gitlab-work
sbx run codex --kit sbx/gitlab --kit-arg gitlab.host=gitlab.example.com --kit-arg gitlab.service=gitlab-work
```

`gitlab.example.com` を実際のホスト名に置き換え、`sbx policy allow network` で接続先への通信を許可します。指定方法は `sbx policy allow network --help` で確認してください。

### Herdr 連携のトラブルシューティング

Herdr のペインで起動した Codex の実行シェルで `HERDR_ENV` が `1` にならない場合は、ホストで `sbx stop <サンドボックス名>` を実行してください。

`sbx-herdr connect` でサンドボックスを Herdr に登録し、Herdr が接続している状態で停止すると、サンドボックスは自動で起動します。

サンドボックスの起動後に Herdr のペインから Codex を起動すると、Codex の app-server が Herdr の環境変数を引き継ぎます。  
Codex の実行シェルで `HERDR_ENV` が `1` になったことを確認してください。

## xfce4 設定の反映

`chezmoi apply` だけでは xfce4 の設定は反映されません。

```sh
pkill xfconfd
```

その後ログインし直すと xfconfd が再起動し、設定を読み込みます。
