# WA-AKG v1.8.0 para o KZBox.
# O Dockerfile original instala sem as dependências de montagem e falha; aqui a instalação inclui todas.
FROM node:26-alpine AS builder
RUN apk add --no-cache openssl ca-certificates git
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
ENV DATABASE_URL="mysql://build:build@localhost:3306/wa_akg"
ENV AUTH_SECRET="valor_so_para_a_montagem_sem_uso_no_servidor"
ENV NEXTAUTH_SECRET="valor_so_para_a_montagem_sem_uso_no_servidor"
RUN git init -q . \
 && git fetch -q --depth 1 https://github.com/mrifqidaffaaditya/WA-AKG.git 34f4f82fbfd17b7d013994e88147308a89e8ff6d \
 && git checkout -q FETCH_HEAD && rm -rf .git
# Bibliotecas atualizadas em 24/12/2026, sem as falhas graves conhecidas. As versões exatas estão em package-lock.json.
COPY package.json package-lock.json ./
RUN npm ci --include=dev --legacy-peer-deps && npm cache clean --force
RUN npx prisma generate && NODE_ENV=production npm run build

FROM node:26-alpine
RUN apk add --no-cache openssl ca-certificates
WORKDIR /app
COPY --from=builder --chown=node:node /app/package*.json ./
COPY --from=builder --chown=node:node /app/node_modules ./node_modules
COPY --from=builder --chown=node:node /app/.next ./.next
COPY --from=builder --chown=node:node /app/src ./src
COPY --from=builder --chown=node:node /app/prisma ./prisma
COPY --from=builder --chown=node:node /app/public ./public
COPY --from=builder --chown=node:node /app/tsconfig.json /app/next.config.ts ./
COPY --from=builder --chown=node:node /app/scripts ./scripts
RUN mkdir -p data/media data/auth uploads && chown -R node:node data uploads
USER node
ENV NODE_ENV=production PORT=3000 HOSTNAME=0.0.0.0
EXPOSE 3000
CMD ["node", "node_modules/tsx/dist/cli.mjs", "src/server/index.ts"]
