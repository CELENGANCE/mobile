import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const _termsSections = <Map<String, String>>[
  {
    'title': 'Scope of Services',
    'body':
        'Celengance is a personal finance management application designed '
        'to help users track income and expenses, scan shopping receipts '
        'using OCR, manage savings goals, and access financial health '
        'analysis and AI-assisted financial planning.',
  },
  {
    'title': 'Account & User Responsibilities',
    'body':
        'Users must register with accurate information and maintain the '
        'confidentiality of their passwords. Users are responsible for '
        'the accuracy of their transactions, income, expenses, and savings '
        'goals, as this information affects financial health scores '
        'and AI-generated analysis.',
  },
  {
    'title': 'Financial Analysis & AI Recommendations',
    'body':
        'AI Insights, Financial Health Scores, financial goal settings, '
        'and the AI consultation assistant provide guidance on cash flow '
        'management, spending evaluation, and financial and investment '
        'strategies based on user profiles and goals.\n\n'
        'AI-generated results are intended for informational and '
        'consideration purposes and do not guarantee outcomes. '
        'All financial and investment decisions remain the sole '
        'responsibility and choice of the user.',
  },
  {
    'title': 'Privacy & Data Protection',
    'body':
        'Account information, including names and email addresses, '
        'transaction records, receipt images, and financial behavior '
        'profiles, is collected and processed by the system and AI '
        'technology to operate application features and generate '
        'personalized recommendations.\n\n'
        'Users\' financial data is protected using encryption standards '
        'and is never sold or shared with third parties except where '
        'necessary for technical processing.\n\n'
        'Users have the right to access, update, export, or permanently '
        'delete their transaction records and account information '
        'through the profile settings menu.',
  },
  {
    'title': 'Prohibited Use',
    'body':
        'Users must not use the application for unlawful activities, '
        'upload illegal or harmful images or text through OCR or AI '
        'chatbot features, or attempt to hack, automatically extract '
        'data from, or reverse engineer the Celengance system.',
  },
  {
    'title': 'Changes to Services & Terms',
    'body':
        'Celengance may update its features and these terms to improve '
        'service quality and security. Important changes will be '
        'communicated through in-app notifications.',
  },
];

const _agreement =
    'By creating an account, you confirm that you have read and agree '
    'to Celengance\'s Terms and Conditions and Privacy Policy.';

// Preserve the original public variable.
final String celenganceTerms = [
  'Celengance Terms and Conditions',
  ..._termsSections.asMap().entries.map(
    (entry) =>
        '${entry.key + 1}. ${entry.value['title']}\n'
        '${entry.value['body']}',
  ),
  _agreement,
].join('\n\n');

Future<void> showCelenganceTerms(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final screenHeight = MediaQuery.sizeOf(dialogContext).height;

      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,

        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),

        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 460,
            maxHeight: screenHeight * 0.85,
          ),

          child: Padding(
            padding: const EdgeInsets.all(24),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.primary,
                        size: 23,
                      ),
                    ),

                    const Spacer(),

                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                        size: 23,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // TITLE
                const Text(
                  'Terms & Privacy',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Please review our terms and privacy policy.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 16),

                const Divider(color: AppColors.border, height: 1),

                const SizedBox(height: 16),

                // SCROLLABLE CONTENT
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < _termsSections.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 22),
                            child: _buildSection(
                              number: i + 1,
                              title: _termsSections[i]['title']!,
                              body: _termsSections[i]['body']!,
                            ),
                          ),

                        // AGREEMENT NOTE
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.mint.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: AppColors.emerald,
                                size: 18,
                              ),

                              SizedBox(width: 10),

                              Expanded(
                                child: Text(
                                  _agreement,
                                  style: TextStyle(
                                    color: AppColors.emerald,
                                    fontSize: 12,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                const Divider(color: AppColors.border, height: 1),

                const SizedBox(height: 16),

                // CLOSE BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(dialogContext),

                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),

                    child: const Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Widget _buildSection({
  required int number,
  required String title,
  required String body,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 26,
        child: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            number.toString().padLeft(2, '0'),
            style: const TextStyle(
              color: AppColors.emerald,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),

      const SizedBox(width: 6),

      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              body,
              style: const TextStyle(
                color: Color(0xFF626E66),
                fontSize: 12,
                fontWeight: FontWeight.w400,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
