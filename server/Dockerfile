FROM node:22-bookworm-slim AS build

WORKDIR /app

COPY package.json package-lock.json ./
COPY prisma ./prisma
RUN npm ci
RUN npx prisma generate

COPY tsconfig.json ./
COPY src ./src
RUN npm run build

FROM node:22-bookworm-slim AS runtime

WORKDIR /app

COPY package.json package-lock.json ./
COPY prisma ./prisma
RUN npm ci

ENV NODE_ENV=production

RUN npx prisma generate

COPY --from=build /app/dist ./dist

EXPOSE 8080

CMD ["sh", "-c", "npm run start:prod"]
