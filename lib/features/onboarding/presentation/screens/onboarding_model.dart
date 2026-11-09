import 'package:locked_in/core/constants/app_images.dart';

enum OnboardingPageType {
  boot,
  account,
  screenTime,
  focusDemo,
  accountability,
  summary,
}

class OnboardingModel {
  final String title;
  final String description;
  final String? image;
  final OnboardingPageType pageType;

  OnboardingModel({
    required this.title,
    required this.description,
    required this.pageType,
    this.image,
  });
}

/// Paragraphs inside [OnboardingModel.description] are separated by a blank
/// line ("\n\n") and are rendered with extra spacing between them.
final List<OnboardingModel> onboardingPages = [
  OnboardingModel(
    title: 'Welcome to Locked In',
    description:
    'Everyone knows they have a phone addiction, but almost none of them do anything about it.',
    image: AppImages.logoLock,
    pageType: OnboardingPageType.boot,
  ),
  // The heading of this page is a platform specific image (iPhone / Samsung),
  // so no title text or description is rendered.
  OnboardingModel(
    title: 'What is your screen time?',
    description: '',
    pageType: OnboardingPageType.screenTime,
  ),
  OnboardingModel(
    title: 'What is a focus session?',
    description:
        'To get your screen time down, use a focus session.\n\n'
        'Select an app, select how long you want it to be locked for, and watch the app get locked. This means you will not have access to the app until the timer ends.',
    image: AppImages.logoLock,
    pageType: OnboardingPageType.focusDemo,
  ),
  OnboardingModel(
    title: 'No early escape',
    description:
    'Most focus apps let you cheat and end the session whenever.\n\n'
        'Locked In makes it impossible to open the app before your lock finishes unless your accountability partner lets you back in.',
    image: AppImages.lockedPhone,
    pageType: OnboardingPageType.accountability,
  ),
  OnboardingModel(
    title: 'Accountability Partner',
    description:
    "Set up someone you trust to be an accountability partner. They can let you back into a locked app in an emergency, it's up to them whether it counts as one.",
    image: AppImages.accountabilityPartner,
    pageType: OnboardingPageType.summary,
  ),
];