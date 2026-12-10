"""Track the first successful user login.

Revision ID: 74a131b7c96a
Revises: 0025b4d9acf6
Create Date: 2026-12-10
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "74a131b7c96a"
down_revision: Union[str, Sequence[str], None] = "0025b4d9acf6"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "users",
        sa.Column("first_login_at", sa.DateTime(timezone=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("users", "first_login_at")
