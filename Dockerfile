#
# ---- Base Node ----
FROM node:10-alpine AS base
# set working directory
WORKDIR /usr/src/app

# copy project file
COPY package*.json ./
EXPOSE 8000
# copy app sources
COPY . .

#
# ---- Dependencies ----
FROM base AS dependencies
RUN apk add --no-cache make gcc g++ python python3 linux-headers udev git
RUN git config --global url."https://github.com".insteadOf "ssh://git@github.com"
# install node packages
RUN npm set progress=false && npm config set depth 0
RUN npm ci

#
# ---- Test ----
# run linters, setup and tests
FROM dependencies AS test
#RUN  npm run lint && npm run setup && npm run test
RUN  npm run test

#
# ---- Dev ----
FROM dependencies AS dev
RUN npm install && npm install -g nodemon
# copy production node_modules
COPY --from=dependencies /usr/src/app/node_modules node_modules
# define CMD
CMD [ "npm", "run", "start-server" ]

# Patch lw.comm-server (external npm module) to also detect rebranded GRBL
# firmwares, e.g. the Longer 5 (10W) which reports "SimpleLaser 1.1h":
# - accept banners matching /^(Grbl|SimpleLaser)\s*\d/ instead of only indexOf('Grbl') === 0
# - extract the version anywhere in the banner instead of a fixed substr(5, 4) offset
RUN sed -i \
      -e "s#data.indexOf('Grbl') === 0#/^(Grbl\|SimpleLaser)\\\\s*\\\\d/.test(data)#g" \
      -e "s#fVersion = data.substr(5, 4);#fVersion = (data.match(/[0-9]+\\\\.[0-9]+[a-zA-Z]?/) \|\| ['', 'unknown'])[1];#g" \
      node_modules/lw.comm-server/server.js \
 && grep -q SimpleLaser node_modules/lw.comm-server/server.js
