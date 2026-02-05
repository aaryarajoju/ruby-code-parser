# Static Analysis Report

## SRP: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 1.0
- Confidence: 0.95
- Reason: Class exposes 32 methods (limit: 4).
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## SRP: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 1.0
- Confidence: 0.95
- Reason: Class directly instantiates 12 collaborators.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## DIP: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 1.0
- Confidence: 0.95
- Reason: Directly instantiates 12 concrete collaborators; prefer dependency injection.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## LAW_OF_DEMETER: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.6
- Confidence: 0.8
- Reason: Method `list` contains a call chain of length 3.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## LAW_OF_DEMETER: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.6
- Confidence: 0.8
- Reason: Method `delete_signup` contains a call chain of length 3.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## LAW_OF_DEMETER: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.6
- Confidence: 0.8
- Reason: Method `delete_signup_as_instructor` contains a call chain of length 3.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## LAW_OF_DEMETER: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.6
- Confidence: 0.8
- Reason: Method `set_priority` contains a call chain of length 3.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## LAW_OF_DEMETER: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.6
- Confidence: 0.8
- Reason: Method `show_team` contains a call chain of length 3.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## LAW_OF_DEMETER: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.6
- Confidence: 0.8
- Reason: Method `update_max_choosers` contains a call chain of length 3.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.65
- Confidence: 0.8500000000000001
- Reason: Method `delete_all_topics_for_assignment` manipulates external state 3 times vs 0 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.6
- Confidence: 0.8
- Reason: Method `delete_all_selected_topics` manipulates external state 3 times vs 1 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.7
- Confidence: 0.8999999999999999
- Reason: Method `signup_as_instructor_action` manipulates external state 4 times vs 0 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.95
- Confidence: 0.95
- Reason: Method `delete_signup` manipulates external state 9 times vs 0 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 1.0
- Confidence: 0.95
- Reason: Method `delete_signup_as_instructor` manipulates external state 13 times vs 0 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.75
- Confidence: 0.95
- Reason: Method `set_priority` manipulates external state 6 times vs 1 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.8500000000000001
- Confidence: 0.95
- Reason: Method `switch_original_topic_to_approved_suggested_topic` manipulates external state 7 times vs 0 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.7
- Confidence: 0.8999999999999999
- Reason: Method `update_existing_topic` manipulates external state 4 times vs 0 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.8
- Confidence: 0.95
- Reason: Method `update_max_choosers` manipulates external state 6 times vs 0 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## INFORMATION_EXPERT: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 0.7
- Confidence: 0.8999999999999999
- Reason: Method `ad_info` manipulates external state 9 times vs 5 local accesses.
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.

## ENCAPSULATION: SignUpSheetController
- File: `/Users/aarya.rajoju/CODE/temp/ruby-code-parser-work/temp_downloads/app_controllers_sign_up_sheet_controller.rb`
- Score: 1.0
- Confidence: 0.95
- Reason: Has 100.0% public methods (limit: 60.0%).
- Justification: Heuristic fallback confirmation based on strong static signals.
- Suggested Fix: Extract collaborators and follow the cited principle.
