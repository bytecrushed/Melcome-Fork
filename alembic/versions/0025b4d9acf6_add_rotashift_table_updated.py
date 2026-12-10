"""Compatibility revision for the Rota shifts description migration.

Revision ID: 0025b4d9acf6
Revises: 0da085b78b0d
Create Date: 2026-07-22 12:26:17.336898

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '0025b4d9acf6'
down_revision: Union[str, Sequence[str], None] = '0da085b78b0d'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Keep the former duplicate revision as a no-op in the linear history."""


def downgrade() -> None:
    """Keep the Rota shifts description while downgrading through this alias."""
