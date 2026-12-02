{ "backend" => "Backend", "frontend" => "Frontend", "product" => "Product", "general" => "General" }.each do |slug, name|
  Agent.find_or_initialize_by(slug: slug).update!(name: name)
end
