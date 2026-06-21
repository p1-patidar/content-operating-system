require 'xcodeproj'

project_path = 'macos/Runner.xcodeproj'
file_name = 'GoogleService-Info.plist'
group_name = 'Runner'

puts "Opening #{project_path}..."
project = Xcodeproj::Project.open(project_path)

# Find the group
group = project.main_group.find_subpath(group_name, true)
if group.nil?
  puts "Group #{group_name} not found!"
  exit 1
end

# Check if file is already in group
file_ref = group.find_file_by_path(file_name)
if file_ref
  puts "#{file_name} already exists in group."
else
  puts "Adding #{file_name} to group..."
  file_ref = group.new_file(file_name)
end

# Add to targets
project.targets.each do |target|
  if target.name == 'Runner'
    puts "Checking target #{target.name}..."
    resources_phase = target.resources_build_phase
    if resources_phase.files_references.include?(file_ref)
      puts "File already in Resources build phase."
    else
      puts "Adding file to Resources build phase..."
      resources_phase.add_file_reference(file_ref)
    end
  end
end

project.save
puts "Project saved!"
