#!/bin/bash
cd "$(dirname "$0")"
case "$1" in
  local)   cd backend && npm install && npm start ;;
  docker)  docker build -t dojo . && docker run -d --name dojo -p 3000:3000 -e GROQ_API_KEY="$GROQ_API_KEY" -v dojo-data:/data dojo ;;
  compose) docker compose up  --build ;;
  stop)    docker rm -f dojo; docker compose down ;;
esac
