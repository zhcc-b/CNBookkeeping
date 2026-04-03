#!/usr/bin/env ruby

require 'fileutils'

begin
  require 'xcodeproj'
rescue LoadError
  abort("Install the xcodeproj gem first: gem install --user-install xcodeproj --no-document")
end

ROOT = File.expand_path('..', __dir__)
PROJECT_PATH = File.join(ROOT, 'QuickSpend.xcodeproj')

FileUtils.rm_rf(PROJECT_PATH)
project = Xcodeproj::Project.new(PROJECT_PATH)

app_target = project.new_target(:application, 'QuickSpend', :ios, '18.0')
widget_target = project.new_target(:app_extension, 'QuickSpendWidget', :ios, '18.0')

def configure_target(target, bundle_id:, info_plist:, entitlements:, deployment_target:, app_extension_only:, accent_color: false)
  target.build_configurations.each do |config|
    settings = config.build_settings
    settings['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_id
    settings['SWIFT_VERSION'] = '6.0'
    settings['IPHONEOS_DEPLOYMENT_TARGET'] = deployment_target
    settings['INFOPLIST_FILE'] = info_plist
    settings['CODE_SIGN_ENTITLEMENTS'] = entitlements
    settings['GENERATE_INFOPLIST_FILE'] = 'NO'
    settings['TARGETED_DEVICE_FAMILY'] = '1,2'
    settings['APPLICATION_EXTENSION_API_ONLY'] = app_extension_only ? 'YES' : 'NO'
    settings['DEVELOPMENT_TEAM'] = ''
    settings['CODE_SIGN_STYLE'] = 'Automatic'
    settings['PRODUCT_NAME'] = target.name
    settings['SWIFT_EMIT_LOC_STRINGS'] = 'YES'
    settings['ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME'] = 'AccentColor' if accent_color
  end
end

configure_target(
  app_target,
  bundle_id: 'com.quickspend.app',
  info_plist: 'QuickSpend/Info.plist',
  entitlements: 'QuickSpend/QuickSpend.entitlements',
  deployment_target: '18.0',
  app_extension_only: false,
  accent_color: true
)

configure_target(
  widget_target,
  bundle_id: 'com.quickspend.app.widget',
  info_plist: 'QuickSpendWidget/Info.plist',
  entitlements: 'QuickSpendWidget/QuickSpendWidget.entitlements',
  deployment_target: '18.0',
  app_extension_only: true
)

project.root_object.attributes['TargetAttributes'] ||= {}
project.root_object.attributes['TargetAttributes'][widget_target.uuid] = {
  'ProvisioningStyle' => 'Automatic'
}
project.root_object.attributes['TargetAttributes'][app_target.uuid] = {
  'ProvisioningStyle' => 'Automatic'
}

frameworks_group = project.frameworks_group

%w[
  SwiftUI
  SwiftData
].each do |framework|
  ref = frameworks_group.new_file("System/Library/Frameworks/#{framework}.framework")
  app_target.frameworks_build_phase.add_file_reference(ref, true)
end

%w[
  SwiftUI
  SwiftData
  WidgetKit
  AppIntents
].each do |framework|
  ref = frameworks_group.new_file("System/Library/Frameworks/#{framework}.framework")
  widget_target.frameworks_build_phase.add_file_reference(ref, true)
end

shared_group = project.main_group.new_group('Shared', 'QuickSpend/Shared')
app_group = project.main_group.new_group('QuickSpend', 'QuickSpend')
widget_group = project.main_group.new_group('QuickSpendWidget', 'QuickSpendWidget')
scripts_group = project.main_group.new_group('scripts', 'scripts')

shared_sources = Dir.glob(File.join(ROOT, 'QuickSpend/Shared/**/*.swift')).sort
app_sources = Dir.glob(File.join(ROOT, 'QuickSpend/{App,Features}/**/*.swift')).sort
widget_sources = Dir.glob(File.join(ROOT, 'QuickSpendWidget/**/*.swift')).sort

def ensure_group(root_group, relative_directory)
  current_group = root_group

  relative_directory.split('/').reject(&:empty?).each do |component|
    existing_group = current_group.children.find do |child|
      child.isa == 'PBXGroup' && child.display_name == component
    end

    current_group = existing_group || current_group.new_group(component, component)
  end

  current_group
end

def add_file_reference(root_group, relative_path)
  directory = File.dirname(relative_path)
  basename = File.basename(relative_path)
  parent_group = directory == '.' ? root_group : ensure_group(root_group, directory)

  existing_file = parent_group.files.find { |file| file.path == basename }
  return existing_file if existing_file

  parent_group.new_file(basename)
end

def add_source_files(group, target, files, root, trim_prefix:)
  files.each do |path|
    relative = path.delete_prefix("#{root}/").delete_prefix(trim_prefix)
    reference = add_file_reference(group, relative)
    target.add_file_references([reference])
  end
end

add_source_files(shared_group, app_target, shared_sources, ROOT, trim_prefix: 'QuickSpend/Shared/')
add_source_files(app_group, app_target, app_sources, ROOT, trim_prefix: 'QuickSpend/')
add_source_files(shared_group, widget_target, shared_sources, ROOT, trim_prefix: 'QuickSpend/Shared/')
add_source_files(widget_group, widget_target, widget_sources, ROOT, trim_prefix: 'QuickSpendWidget/')

[
  'QuickSpend/Assets.xcassets',
  'QuickSpend/Info.plist',
  'QuickSpend/QuickSpend.entitlements'
].each do |path|
  reference = add_file_reference(app_group, path.delete_prefix('QuickSpend/'))
  app_target.resources_build_phase.add_file_reference(reference, true) if path.end_with?('.xcassets')
end

[
  'QuickSpendWidget/Assets.xcassets',
  'QuickSpendWidget/Info.plist',
  'QuickSpendWidget/QuickSpendWidget.entitlements'
].each do |path|
  reference = add_file_reference(widget_group, path.delete_prefix('QuickSpendWidget/'))
  widget_target.resources_build_phase.add_file_reference(reference, true) if path.end_with?('.xcassets')
end

script_reference = scripts_group.new_file('generate_xcodeproj.rb')
script_reference.set_path('scripts/generate_xcodeproj.rb')

app_target.add_dependency(widget_target)
embed_phase = app_target.new_copy_files_build_phase('Embed App Extensions')
embed_phase.symbol_dst_subfolder_spec = :plug_ins
embed_phase.add_file_reference(widget_target.product_reference, true)

project.recreate_user_schemes
project.save

workspace_dir = File.join(PROJECT_PATH, 'project.xcworkspace')
FileUtils.mkdir_p(workspace_dir)
File.write(
  File.join(workspace_dir, 'contents.xcworkspacedata'),
  <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <Workspace
       version = "1.0">
       <FileRef
          location = "self:">
       </FileRef>
    </Workspace>
  XML
)

shared_schemes_dir = File.join(PROJECT_PATH, 'xcshareddata', 'xcschemes')
FileUtils.mkdir_p(shared_schemes_dir)

Dir.glob(File.join(PROJECT_PATH, 'xcuserdata', '**', '*.xcscheme')).each do |scheme_path|
  FileUtils.cp(scheme_path, File.join(shared_schemes_dir, File.basename(scheme_path)))
end
