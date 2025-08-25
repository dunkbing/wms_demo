import frappe


def _get_client_from_doc(document) -> str | None:
	"""Resolve client for a given voucher document.

	Order of precedence:
	1) Explicit `client` custom field on the document
	2) Standard `customer` field (e.g., Delivery Note)
	"""
	client = getattr(document, "client", None) or getattr(document, "customer", None)
	return client or None


def tag_client_on_sle(doc, method):
	"""Backfill `client` on Stock Ledger Entries created by this voucher.

	Requires a Custom Field `client` on `Stock Ledger Entry`.
	No-op if the column is absent.
	"""
	client = _get_client_from_doc(doc)
	if not client:
		return

	# Ensure column exists to avoid failing on fresh benches
	if not frappe.db.has_column("Stock Ledger Entry", "client"):
		return

	entries = frappe.get_all(
		"Stock Ledger Entry",
		filters={"voucher_type": doc.doctype, "voucher_no": doc.name},
		pluck="name",
	)
	if not entries:
		return

	for name in entries:
		frappe.db.set_value("Stock Ledger Entry", name, "client", client, update_modified=False)


