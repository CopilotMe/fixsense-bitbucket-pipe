FROM alpine:3.19
RUN apk add --no-cache bash curl jq findutils
COPY pipe.sh /pipe.sh
RUN chmod +x /pipe.sh
ENTRYPOINT ["/pipe.sh"]
