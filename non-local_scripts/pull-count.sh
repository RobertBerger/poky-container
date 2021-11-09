#!/bin/bash
curl -s https://hub.docker.com/v2/repositories/reliableembeddedsystems/poky-container/ | jq -r ".pull_count"
