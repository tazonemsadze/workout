# Adds the SwiftUI widget extension to Flutter's Runner.xcodeproj.
# Run once from the repo root: ruby scripts/add_widget_target.rb
# (Already applied in git; kept so the step can be redone after `flutter create`.)
require 'xcodeproj'

project_path = File.join(__dir__, '..', 'ios', 'Runner.xcodeproj')
project = Xcodeproj::Project.open(project_path)
abort 'WorkoutWidget target already exists' if project.targets.any? { |t| t.name == 'WorkoutWidget' }

runner = project.targets.find { |t| t.name == 'Runner' }
widget = project.new_target(:app_extension, 'WorkoutWidget', :ios, '17.0', nil, :swift)

group = project.main_group.new_group('WorkoutWidget', 'WorkoutWidget')
Dir.glob(File.join(__dir__, '..', 'ios', 'WorkoutWidget', '*.swift')).sort.each do |f|
  widget.source_build_phase.add_file_reference(group.new_file(File.basename(f)))
end
group.new_file('Info.plist')
group.new_file('WorkoutWidget.entitlements')
font = group.new_file('../../assets/fonts/Geist-Light.ttf')
widget.resources_build_phase.add_file_reference(font)

# Build settings for every configuration the project has (Debug, Release, Profile).
project.build_configurations.each do |pc|
  bc = widget.build_configuration_list[pc.name] || widget.add_build_configuration(pc.name, pc.name == 'Debug' ? :debug : :release)
  s = bc.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'io.workoutwidget.workout.widget'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = 'WorkoutWidget/Info.plist'
  s['CODE_SIGN_ENTITLEMENTS'] = 'WorkoutWidget/WorkoutWidget.entitlements'
  s['SWIFT_VERSION'] = '5.0'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  s['TARGETED_DEVICE_FAMILY'] = '1'
  s['SKIP_INSTALL'] = 'YES'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['FLUTTER_BUILD_NAME'] = '1.0.0'
  s['FLUTTER_BUILD_NUMBER'] = '1'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  s['SWIFT_EMIT_LOC_STRINGS'] = 'YES'
  s['ENABLE_BITCODE'] = 'NO'
end

# Runner: entitlements, depend on the widget and embed it.
runner.build_configurations.each { |bc| bc.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements' }
project.main_group['Runner'].new_file('Runner.entitlements') if project.main_group['Runner']
runner.add_dependency(widget)
embed = project.new(Xcodeproj::Project::Object::PBXCopyFilesBuildPhase)
embed.name = 'Embed Foundation Extensions'
embed.symbol_dst_subfolder_spec = :plug_ins
build_file = embed.add_file_reference(widget.product_reference)
build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
# Before Flutter's "Thin Binary" script, which otherwise makes a build cycle.
thin = runner.build_phases.index { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
runner.build_phases.insert(thin || runner.build_phases.length, embed)

project.save
puts 'Added WorkoutWidget target'
