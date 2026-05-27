# Uncomment the next line to define a global platform for your project
platform :ios, '17.6'

target 'IIP505' do
  # Comment the next line if you don't want to use dynamic frameworks
  use_frameworks!

  # Pods for IIP505
  pod 'RevenueCat', '5.47.0'
  pod 'RevenueCatUI', '5.47.0'
  pod 'Adjust', '5.5.0'

end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['ENABLE_USER_SCRIPT_SANDBOXING'] = 'NO'
    end
  end
end
