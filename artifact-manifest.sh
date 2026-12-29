# shellcheck shell=bash
copies=() multisite_sites=()
# shellcheck source=/dev/null
source .github/acquia-artifact.sh

if (( ${#multisite_sites[@]} )); then
  copies+=(docroot/sites/sites.php=conf/pipelines/sites.php)
  for site in "${multisite_sites[@]}"; do
    [[ "$site" =~ ^[a-zA-Z0-9_-]+$ ]] || { echo "Invalid multisite directory: $site" >&2; return 1; }
    copies+=(
      "docroot/sites/$site/settings.php=conf/drupal/settings.$site.php"
      "docroot/sites/$site/settings.pipelines.php=conf/pipelines/settings.$site.pipelines.php"
      "docroot/sites/$site/services.yml=conf/drupal/services.$site.yml"
      "docroot/sites/$site/memcache.yml=conf/drupal/memcache.yml"
    )
  done
fi
