# Flutter plugin pod. It depends on the Rewardrail iOS SDK pod, which is not on CocoaPods trunk (trunk takes no new
# pods): the app's Podfile must say where it comes from, e.g.
#   pod 'RewardrailOfferwall', :git => 'https://github.com/WlikiTech/offerwall-ios.git', :tag => '0.2.0'
Pod::Spec.new do |s|
  s.name             = 'rewardrail_offerwall'
  s.version          = '0.2.0'
  s.summary          = 'Rewardrail offerwall for Flutter apps (iOS side).'
  s.description      = 'Flutter bridge to the Rewardrail iOS SDK: opens the offerwall and reports its events to Dart.'
  s.homepage         = 'https://offer.trackopia.in/docs'
  s.license          = { :type => 'Proprietary', :file => '../LICENSE' }
  s.author           = 'Rewardrail'
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.resource_bundles = { 'rewardrail_offerwall_privacy' => ['Resources/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.dependency 'RewardrailOfferwall', '0.2.0'
  s.platform         = :ios, '14.0'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version    = '5.7'
end
