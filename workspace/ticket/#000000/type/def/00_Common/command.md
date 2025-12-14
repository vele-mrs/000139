## Command

### リポジトリの初期化
カレントディレクトリに .git フォルダを作成し、Gitリポジトリを初期化する
```
git init
```

### リモートの登録
ローカルリポジトリにリモートリポジトリ（外部サーバー）を登録する。
```
git remote add origin https://github.com/vele-mrs/xxxxxx.git
```

### リモートへの一括反映 (または) 変更のプッシュ
全ての変更ファイルをステージングし、指定されたメッセージでコミットを作成後、リモートリポジトリ（originのmainブランチ）へ変更を送信する。
```
git add * && git commit -m "commit" && git push origin main
```