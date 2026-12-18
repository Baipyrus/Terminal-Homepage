# Uses the latest LTS release of NodeJS
FROM node:26.15.1@sha256:f7efbd697621b9f37c18767f5e02f116b2301818fb967b56ee7c049fa5d64be4 AS builder

# Stores the project files in /app
WORKDIR /app

COPY ./package.json ./
COPY ./package-lock.json ./

# Write default environment variables
# NOTE: Should be overwridden in production use.
# Can be copied from a temporary countainer to
# create a persistent database.
ENV DATABASE_URL="local.db"

# Reinstalls all dependencies cleanly
RUN npm ci

# Build the project using the node adapter
COPY ./ ./
RUN npm run postinstall
RUN npm run build

# Initialize database with drizzle
RUN npm run db:push -- --force

FROM node:26.15.1@sha256:f7efbd697621b9f37c18767f5e02f116b2301818fb967b56ee7c049fa5d64be4

# Sets the production runtime user
USER node:node

# Stores the project files in /app
WORKDIR /app

# Copies production build to the image
COPY --from=builder --chown=node:node /app/build ./build/
COPY --from=builder --chown=node:node /app/local.db ./
COPY --from=builder --chown=node:node /app/scripts/inject-origin.sh ./scripts/

# NOTE: All neccessary files should already have been
# installed/copied (see: `npm run postbuild:install`).

EXPOSE 3000

# Starts the node server
CMD ["sh", "-c", "bash scripts/inject-origin.sh && exec node ./build"]
