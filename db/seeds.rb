puts("==================> create_countries")
%w[colombia].each do |name|
  Country.find_or_create_by!(name: name)
end

puts("==================> create_languages")
%w[spanish english].each do |name|
  Language.find_or_create_by!(name: name)
end

puts("==================> create_licenses")
License.sync_catalog
