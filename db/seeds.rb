puts("==================> create_languages")
languages = [
  { name: "spanish" },
  { name: "english" }
]

languages.each do |language|
  Language.find_or_create_by!(name: language[:name])
end

puts("==================> create_licenses")
License.sync_catalog

Dir.glob(File.join(__dir__, "seeds", "**", "*.seeds.rb")).sort.each { |path| load(path) }
