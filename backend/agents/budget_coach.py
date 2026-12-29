from fastapi import APIRouter
from pydantic import BaseModel, Field

router = APIRouter(
    prefix="/api/v1/budget",
    tags=["Budget Coach"]
)


class BudgetRequest(BaseModel):

    monthly_income: int = Field(
        ge=0, le=100000000, strict=True
    )

    essential_expenses: int = Field(
        ge=0, le=100000000, strict=True
    )

    discretionary_expenses: int = Field(
        ge=0, le=100000000, strict=True
    )

    debt_payments: int = Field(
        ge=0, le=100000000, strict=True
    )

    savings_target: int = Field(
        default=0, ge=0, le=100000000, strict=True
    )


@router.post("/plan")
def calculate_budget(payload: BudgetRequest):

    income = payload.monthly_income

    total_expenses = (
        payload.essential_expenses
        + payload.discretionary_expenses
        + payload.debt_payments
    )

    balance = income - total_expenses

    surplus = max(balance, 0)
    deficit = max(-balance, 0)

    possible_savings = min(
        payload.savings_target,
        surplus
    )

    savings_gap = (
        payload.savings_target - possible_savings
    )

    remaining_after_savings = (
        surplus - possible_savings
    )

    if balance > 0:
        status = "SURPLUS"

    elif balance < 0:
        status = "DEFICIT"

    else:
        status = "BREAK_EVEN"

    if payload.savings_target == 0:
        savings_status = "NOT_SET"

    elif savings_gap == 0:
        savings_status = "ACHIEVABLE"

    else:
        savings_status = "SHORTFALL"

    def percentage(amount):
        if income == 0:
            return None

        return round(amount / income * 100, 2)

    return {
        "currency": "INR",
        "monthly_income": income,
        "total_expenses": total_expenses,
        "remaining_balance": balance,
        "budget_status": status,
        "surplus": surplus,
        "deficit": deficit,

        "expense_breakdown": {
            "essentials": payload.essential_expenses,
            "discretionary": payload.discretionary_expenses,
            "debt": payload.debt_payments
        },

        "ratios": {
            "expense_percentage": percentage(total_expenses),
            "debt_payment_percentage": percentage(
                payload.debt_payments
            ),
            "surplus_percentage": percentage(surplus)
        },

        "savings": {
            "target": payload.savings_target,
            "possible_savings": possible_savings,
            "target_gap": savings_gap,
            "remaining_after_savings": remaining_after_savings,
            "status": savings_status
        },

        "disclaimer": (
            "This calculation is based on the monthly "
            "figures provided by the user."
        )
    }
