#!/usr/bin/env bash
set -o errexit

bundle install
bundle exec dartsass -I app/assets/stylesheets app/assets/stylesheets/application.scss app/assets/builds/application.css
bin/rails assets:precompile
bin/rails assets:clean
bin/rails db:migrate
bin/rails db:seed
