import 'generated/app_localizations.dart';

String localizedBackendText(AppLocalizations l, Object? value) {
  final text = value?.toString() ?? '';
  switch (text) {
    case 'This calculation is based on the monthly figures provided by the user.':
      return l.budgetDisclaimer;
    case 'These results are preliminary screening matches, not official eligibility confirmation or approval.':
      return l.schemeDisclaimer;
    case 'The message requests sensitive credentials.':
      return l.fraudReasonCredentials;
    case 'An upfront payment is requested to release a loan.':
      return l.fraudReasonAdvance;
    case 'The loan offer promises unusually easy approval.':
      return l.fraudReasonGuarantee;
    case 'The message creates pressure to act quickly.':
      return l.fraudReasonUrgent;
    case 'The message requests a potentially unsafe download.':
      return l.fraudReasonDownload;
    case 'Never share OTPs, PINs or banking passwords.':
      return l.fraudActionNoSecrets;
    case 'Verify the lender through its official website.':
      return l.fraudActionLender;
    case 'Avoid opening suspicious links or downloading unknown apps.':
      return l.fraudActionLinks;
    case 'If you have lost money, contact your bank promptly.':
      return l.fraudActionBank;
    case 'This is an automated multilingual rule-based screening, not a definitive fraud determination. No lender or link has been independently verified. A message without matching indicators may still be unsafe.':
      return l.fraudResultDisclaimer;
    case 'Agriculture':
      return l.dataAgriculture;
    case 'Accident Insurance':
      return l.dataAccident;
    case 'Life Insurance':
      return l.dataLife;
    case 'Senior Citizens':
      return l.dataSenior;
    case 'Money Management':
      return l.dataMoney;
    case 'Banking':
      return l.dataBanking;
    case 'Savings':
      return l.dataSavings;
    case 'Economics':
      return l.dataEconomics;
    case 'Loans':
      return l.dataLoans;
    case 'What is a Budget?':
      return l.dataBudgetTitle;
    case 'Understanding Simple Interest':
      return l.dataSimpleTitle;
    case 'The Power of Compounding':
      return l.dataCompoundTitle;
    case 'What is Inflation?':
      return l.dataInflationTitle;
    case 'Needs vs Wants':
      return l.dataNeedsTitle;
    case 'Setting a Savings Goal':
      return l.dataSavingsTitle;
    case 'Understanding Loan Repayment':
      return l.dataLoanTitle;
    case 'Family owns cultivable land in official records.':
      return l.dataLandCriterion;
    case 'Age between 18 and 70 years.':
      return l.dataAge70;
    case 'Has an account with a participating bank or post office.':
      return l.dataBankCriterion;
    case 'Age between 18 and 50 for new enrolment.':
      return l.dataAge50;
    case 'Age 60 years or above.':
      return l.dataAge60;
    case 'Belongs to the Below Poverty Line category.':
      return l.dataBplCriterion;
    case 'Citizen of India.':
      return l.dataCitizenCriterion;
    case 'Income support for landholding farmer families.':
      return l.dataFarmDescription;
    case 'Rs. 6,000 per year in three instalments.':
      return l.dataFarmBenefit;
    case 'Exclusion categories and land records must be verified.':
      return l.dataFarmNote;
    case 'Use New Farmer Registration on the official portal.':
      return l.dataFarmApply;
    case 'Annual accident insurance scheme.':
      return l.dataAccidentDescription;
    case 'Rs. 2 lakh for accidental death or total permanent disability; Rs. 1 lakh for covered partial disability.':
      return l.dataAccidentBenefit;
    case 'Rs. 20 per year.':
      return l.dataAccidentPremium;
    case 'Enrolment requires consent and premium auto-debit.':
      return l.dataAccidentNote;
    case 'Contact a participating bank or post office.':
      return l.dataBankApply;
    case 'Renewable annual life insurance scheme.':
      return l.dataLifeDescription;
    case 'Rs. 2 lakh life insurance cover.':
      return l.dataLifeBenefit;
    case 'Standard annual premium of Rs. 436.':
      return l.dataLifePremium;
    case 'New enrolment, exact age calculation, waiting periods and renewal conditions must be verified.':
      return l.dataLifeNote;
    case 'Pension assistance for eligible BPL senior citizens.':
      return l.dataPensionDescription;
    case 'Central assistance of Rs. 200 monthly for ages 60-79 and Rs. 500 monthly from age 80. State additions may vary.':
      return l.dataPensionBenefit;
    case 'BPL status and applicable government records must be verified.':
      return l.dataPensionNote;
    case 'Contact the local government office or check NSAP on UMANG.':
      return l.dataPensionApply;
    case 'A budget is a plan for managing income and expenses. It helps you understand where your money goes.':
      return l.dataBudgetContent;
    case 'If you earn Rs. 20,000 and spend Rs. 15,000, your remaining balance is Rs. 5,000.':
      return l.dataBudgetExample;
    case 'What is the main purpose of a budget?':
      return l.dataBudgetQuestion;
    case 'To increase spending':
      return l.dataBudgetO1;
    case 'To manage income and expenses':
      return l.dataBudgetO2;
    case 'To borrow more money':
      return l.dataBudgetO3;
    case 'To avoid tracking expenses':
      return l.dataBudgetO4;
    case 'A budget helps you understand and plan your income and expenses.':
      return l.dataBudgetExplanation;
    case 'Simple interest is calculated on the original principal amount.':
      return l.dataSimpleContent;
    case 'Rs. 1,000 at 10 percent simple interest per year earns Rs. 100 in one year.':
      return l.dataSimpleExample;
    case 'What is one year of simple interest on Rs. 2,000 at 10 percent?':
      return l.dataSimpleQuestion;
    case 'Simple interest = Principal x Rate x Time. 2000 x 0.10 x 1 = 200.':
      return l.dataSimpleExplanation;
    case 'Compound interest is calculated on the principal and accumulated interest.':
      return l.dataCompoundContent;
    case 'With annual compounding at 10 percent, Rs. 1,000 becomes Rs. 1,100 after one year and Rs. 1,210 after two years.':
      return l.dataCompoundExample;
    case 'What does compound interest include?':
      return l.dataCompoundQuestion;
    case 'Principal and accumulated interest':
      return l.dataCompoundO1;
    case 'Only the original principal':
      return l.dataCompoundO2;
    case 'Only transaction charges':
      return l.dataCompoundO3;
    case 'No interest':
      return l.dataCompoundO4;
    case 'Compounding adds previously earned interest to the amount used to calculate future interest.':
      return l.dataCompoundExplanation;
    case 'Inflation is a general increase in prices over time. It reduces the purchasing power of money.':
      return l.dataInflationContent;
    case 'If a product costs Rs. 100 today and Rs. 110 later, its price has increased by 10 percent.':
      return l.dataInflationExample;
    case 'What generally happens to purchasing power when prices rise and income stays unchanged?':
      return l.dataInflationQuestion;
    case 'It increases':
      return l.dataInflationO1;
    case 'It remains unchanged':
      return l.dataInflationO2;
    case 'It doubles':
      return l.dataInflationO3;
    case 'It decreases':
      return l.dataInflationO4;
    case 'When prices increase, the same amount of money generally buys fewer goods and services.':
      return l.dataInflationExplanation;
    case 'Needs are essential expenses, while wants are optional expenses. Their classification can depend on individual circumstances.':
      return l.dataNeedsContent;
    case 'Basic groceries are generally a need, while an optional entertainment subscription is usually a want.':
      return l.dataNeedsExample;
    case 'Which is generally an essential expense?':
      return l.dataNeedsQuestion;
    case 'Luxury accessories':
      return l.dataNeedsO1;
    case 'Basic groceries':
      return l.dataNeedsO2;
    case 'Optional streaming subscription':
      return l.dataNeedsO3;
    case 'Designer clothing':
      return l.dataNeedsO4;
    case 'Basic groceries support everyday nutritional needs.':
      return l.dataNeedsExplanation;
    case 'A savings goal defines an amount you want to accumulate over a particular period.':
      return l.dataSavingsContent;
    case 'A goal of Rs. 12,000 in 12 months requires Rs. 1,000 per month, ignoring interest.':
      return l.dataSavingsExample;
    case 'How much must you save monthly to reach Rs. 6,000 in six months, ignoring interest?':
      return l.dataSavingsQuestion;
    case 'Divide the savings goal by the number of months. 6000 / 6 = 1000.':
      return l.dataSavingsExplanation;
    case 'The total cost of borrowing can include interest and applicable fees in addition to the principal.':
      return l.dataLoanContent;
    case 'If you borrow Rs. 10,000 and make total payments of Rs. 12,000 with no separate fees, your borrowing cost is Rs. 2,000.':
      return l.dataLoanExample;
    case 'If you borrow Rs. 5,000 and repay Rs. 6,000 in total, what is the borrowing cost?':
      return l.dataLoanQuestion;
    case 'Borrowing cost is total repayment minus the principal in this simplified example.':
      return l.dataLoanExplanation;
    default:
      return text.startsWith('Rs. ') && RegExp(r'^Rs\. [0-9,]+$').hasMatch(text)
          ? '\u20B9' + text.substring(4)
          : text;
  }
}
