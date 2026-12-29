#!/usr/bin/env python3
"""Idempotently sync Uptime Kuma v2 monitors from monitors.yml."""

import argparse
import os
import re
import sys
from pathlib import Path

import yaml

ENV_VAR_RE = re.compile(r"\$\{([A-Z0-9_]+)\}")


def expand_env(value):
    if isinstance(value, str):
        def _sub(match):
            var = match.group(1)
            val = os.environ.get(var)
            if val is None or val == "":
                raise KeyError(f"Missing required environment variable: {var}")
            return val
        return ENV_VAR_RE.sub(_sub, value)
    if isinstance(value, list):
        return [expand_env(v) for v in value]
    if isinstance(value, dict):
        return {k: expand_env(v) for k, v in value.items()}
    return value


def build_monitor_payload(mon, defaults, parent_id, MonitorType):
    mtype = mon["type"].lower()
    payload = {
        "name": mon["name"],
        "parent": parent_id,
        "interval": mon.get("interval", defaults.get("interval", 60)),
        "retryInterval": mon.get("retryInterval", defaults.get("retryInterval", 60)),
        "maxretries": mon.get("maxretries", defaults.get("maxretries", 2)),
    }
    if mtype == "http":
        payload["type"] = MonitorType.HTTP
        payload["url"] = mon["url"]
        payload["accepted_statuscodes"] = mon.get(
            "accepted_statuscodes", defaults.get("accepted_statuscodes", ["200-399"])
        )
    elif mtype == "port":
        payload["type"] = MonitorType.PORT
        payload["hostname"] = mon["hostname"]
        payload["port"] = int(mon["port"])
    else:
        raise ValueError(f"Unsupported monitor type '{mtype}' for {mon['name']}")
    return payload


def main():
    parser = argparse.ArgumentParser(description="Sync Uptime Kuma monitors from YAML.")
    parser.add_argument(
        "--config",
        default=str(Path(__file__).with_name("monitors.yml")),
        help="Path to monitors.yml",
    )
    parser.add_argument("--dry-run", action="store_true", help="Print planned changes only")
    parser.add_argument(
        "--include-disabled",
        action="store_true",
        help="Also provision monitors marked enabled: false",
    )
    args = parser.parse_args()

    with open(args.config, "r", encoding="utf-8") as f:
        raw_cfg = yaml.safe_load(f)

    defaults = raw_cfg.get("defaults", {})
    groups = raw_cfg.get("groups", [])

    if args.dry_run:
        count = 0
        for group in groups:
            active = [
                m for m in group.get("monitors", [])
                if args.include_disabled or m.get("enabled", True)
            ]
            if not active:
                continue
            print(f"[GROUP] {group['name']} ({len(active)} monitors)")
            for mon in active:
                target = mon.get("url") or f"{mon.get('hostname')}:{mon.get('port')}"
                print(f"  - [{mon['type']}] {mon['name']} -> {target}")
                count += 1
        print(f"Dry run complete: {count} monitor(s) selected.")
        return

    from uptime_kuma_api import MonitorType, UptimeKumaApi

    kuma_url = os.environ["KUMA_URL"]
    kuma_user = os.environ["KUMA_USER"]
    kuma_password = os.environ["KUMA_PASSWORD"]

    with UptimeKumaApi(kuma_url) as api:
        api.login(kuma_user, kuma_password)
        existing = {m["name"]: m for m in api.get_monitors()}

        created = updated = 0
        for group in groups:
            active = [
                m for m in group.get("monitors", [])
                if args.include_disabled or m.get("enabled", True)
            ]
            if not active:
                continue

            gname = group["name"]
            if gname in existing:
                group_id = existing[gname]["id"]
            else:
                res = api.add_monitor(type=MonitorType.GROUP, name=gname)
                group_id = res["monitorId"]
                existing[gname] = {"id": group_id, "name": gname}
                print(f"Created group: {gname} (id={group_id})")

            for raw_mon in active:
                mon = expand_env(raw_mon)
                payload = build_monitor_payload(mon, defaults, group_id, MonitorType)
                if mon["name"] in existing:
                    mid = existing[mon["name"]]["id"]
                    api.edit_monitor(mid, **payload)
                    updated += 1
                    print(f"Updated monitor: {mon['name']} (id={mid})")
                else:
                    res = api.add_monitor(**payload)
                    created += 1
                    print(f"Created monitor: {mon['name']} (id={res['monitorId']})")

        print(f"Sync complete: {created} created, {updated} updated.")


if __name__ == "__main__":
    sys.exit(main())
