# Книжный квест — server. No dependencies to install: Node runs the TypeScript sources as they are.
FROM node:22-alpine
WORKDIR /app
COPY package.json ./
COPY src ./src
ENV NODE_ENV=production PORT=8080 DATABASE=/data/quest.db
VOLUME /data
EXPOSE 8080
USER node
CMD ["node", "--disable-warning=ExperimentalWarning", "src/main.ts"]
