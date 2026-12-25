"""Combine parallel Medieval Forge research worker outputs into versioned reports."""
from __future__ import annotations
import argparse
import json
import os
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


def collect_results(input_dir: Path) -> dict[str, dict[str, Any]]:
    results: dict[str, dict[str, Any]] = {}
    if not input_dir.exists():
        return results
    for result_path in sorted(input_dir.glob("**/result.json")):
        data = json.loads(result_path.read_text(encoding="utf-8"))
        worker = str(data.get("worker", result_path.parent.name))
        results[worker] = data
    return results


def build_summary(results: dict[str, dict[str, Any]], run_id: str,
                  run_number: str, commit_sha: str) -> str:
    generated = datetime.now(timezone.utc).isoformat()
    lines = [
        "# Medieval Forge Research Factory", "",
        f"- GitHub Actions run: {run_id}",
        f"- Run number: {run_number}",
        f"- Source commit: {commit_sha}",
        f"- Report generated: {generated}",
        f"- Workers completed: **{len(results)}**", "",
        "## Parallel worker results", "",
    ]
    for worker, data in sorted(results.items()):
        lines.extend([
            f"### {data.get('title', worker)}", "",
            f"- Worker ID: {worker}",
            f"- Scope: {data.get('scope', 'Not provided')}",
            f"- Interpretation: {data.get('interpretation', 'No interpretation')}",
        ])
        if worker == "load_path_scaling":
            lines.append(
                f"- Load conservation across {data.get('cases', 0)} cases: "
                f"**{data.get('all_loads_conserved', False)}**"
            )
        elif worker == "material_sensitivity":
            lines.append(f"- Parameter combinations: {data.get('cases', 0)}")
        elif worker == "masonry_contact_topology":
            for pattern, values in data.get("patterns", {}).items():
                lines.append(
                    f"- {pattern}: {values.get('contact_pairs', 0)} contact pairs; "
                    f"{values.get('upper_blocks_with_multiple_lower_contacts', 0)} "
                    "multi-support upper blocks"
                )
        elif worker == "world_chunking":
            lines.append(
                f"- Dirty chunks: {data.get('dirty_chunks', 0)} / "
                f"{data.get('total_chunks', 0)}"
            )
        elif worker == "arch_thrust_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; vertical reactions conserved: "
                f"**{data.get('all_vertical_reactions_conserved', False)}**; "
                f"stable arch+piers: {data.get('stable_case_count', 0)}; "
                f"ring failures: {data.get('unstable_case_count', 0)}; "
                f"abutment checks pass: {data.get('abutment_stable_case_count', 0)}; "
                f"abutment checks fail: {data.get('abutment_unstable_case_count', 0)}"
            )
        elif worker == "rigid_block_dynamic_rocking_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; states: {data.get('state_counts', {})}; "
                f"stable endings: {data.get('stable_ending_count', 0)}; unstable endings: "
                f"{data.get('unstable_ending_count', 0)}; maximum energy residual: "
                f"{data.get('maximum_absolute_energy_balance_residual_j', 0.0):.6f} J"
            )
        elif worker == "rigid_block_pivot_switching_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; states: {data.get('state_counts', {})}; "
                f"impacts / pivot switches: {data.get('total_impact_count', 0)}; "
                f"repeated-impact cases: {data.get('cases_with_multiple_impacts', 0)}; "
                f"maximum energy residual: "
                f"{data.get('maximum_absolute_energy_balance_residual_j', 0.0):.6f} J"
            )


        elif worker == "bonded_stack_rocking_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; states: {data.get('state_counts', {})}; "
                f"max energy residual: {data.get('maximum_absolute_energy_balance_residual_j', 0.0):.6f} J; "
                f"max interface force/moment residuals: "
                f"{data.get('maximum_interface_force_residual_n', 0.0):.3e} N / "
                f"{data.get('maximum_interface_moment_residual_nm', 0.0):.3e} N·m; "
                f"equilibrium conserved: **{data.get('all_interface_equilibrium_conserved', False)}**"
            )
        elif worker == "block_impact_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; momentum conserved: "
                f"**{data.get('all_momentum_conserved', False)}**; "
                f"maximum residual: {data.get('maximum_momentum_residual_kg_m_s', 0.0):.3e} kg·m/s; "
                f"maximum energy gain: {data.get('maximum_energy_gain_j', 0.0):.3e} J"
            )
        elif worker == "lateral_masonry_column_sweep":
            lines.append(
                f"- Columns: {data.get('cases', 0)}; joints checked: "
                f"{data.get('joint_checks', 0)}; horizontal force conservation: "
                f"**{data.get('all_horizontal_forces_conserved', False)}**; "
                f"conservation failures: {data.get('conservation_failures', 0)}; "
                f"stable columns: {data.get('stable_column_count', 0)}; "
                f"unstable columns: {data.get('unstable_column_count', 0)}"
            )
        elif worker == "rigid_block_rocking_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; rocking states: "
                f"{data.get('rocking_state_counts', {})}; sliding failures: "
                f"{data.get('sliding_failures', 0)}; stable blocks: "
                f"{data.get('stable_case_count', 0)}; max rocking interaction: "
                f"{data.get('maximum_rocking_interaction', 0.0):.3f}"
            )
        elif worker == "two_block_lateral_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; force conservation: "
                f"**{data.get('all_horizontal_and_vertical_forces_conserved', False)}**; "
                f"interface sliding failures: {data.get('interface_sliding_failures', 0)}; "
                f"footing sliding failures: {data.get('footing_sliding_failures', 0)}; "
                f"interface bearing failures: {data.get('interface_bearing_failures', 0)}; "
                f"footing bearing failures: {data.get('footing_bearing_failures', 0)}; "
                f"stable systems: {data.get('stable_case_count', 0)}"
            )
        elif worker == "combined_contact_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; contact states: "
                f"{data.get('contact_state_counts', {})}; sliding failures: "
                f"{data.get('sliding_failures', 0)}; bearing failures: "
                f"{data.get('bearing_failures', 0)}; stable cases: "
                f"{data.get('stable_case_count', 0)}; max pressure: "
                f"{data.get('maximum_pressure_pa', 0.0) / 1000:.2f} kPa"
            )
        elif worker == "adjacent_column_lintel_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; all supports present: "
                f"{data.get('all_support_layouts_retained', False)}; force conserved: "
                f"**{data.get('all_force_conserved', False)}**; first moments conserved: "
                f"**{data.get('all_first_moments_conserved', False)}**; left support "
                f"reaction share: {data.get('minimum_left_reaction_share', 0.0):.3f}–"
                f"{data.get('maximum_left_reaction_share', 0.0):.3f}; stable cases: "
                f"{data.get('stable_case_count', 0)}"
            )
        elif worker == "masonry_stack_sweep":
            lines.append(
                f"- Stacks: {data.get('cases', 0)}; individual joints checked: "
                f"{data.get('joint_checks', 0)}; contact states: "
                f"{data.get('contact_state_counts', {})}; stable stacks: "
                f"{data.get('stable_stack_count', 0)}; unstable stacks: "
                f"{data.get('unstable_stack_count', 0)}; resultants conserved: "
                f"**{data.get('all_resultants_conserved', False)}**; maximum "
                f"moment residual: {data.get('maximum_moment_resultant_error_nm', 0.0):.3e} N·m"
            )
        elif worker == "joint_contact_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; contact states: "
                f"{data.get('by_contact_state', {})}; sliding failures: "
                f"{data.get('sliding_failures', 0)}; compression failures: "
                f"{data.get('compression_failures', 0)}; stable: "
                f"{data.get('stable_case_count', 0)}"
            )
        elif worker == "foundation_bearing_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; full compression: "
                f"{data.get('full_compression_cases', 0)}; partial contact: "
                f"{data.get('partial_compression_cases', 0)}; no contact: "
                f"{data.get('no_contact_cases', 0)}; bearing failures: "
                f"{data.get('bearing_capacity_failures', 0)}"
            )
        elif worker == "arch_profile_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; vertical reactions conserved: "
                f"**{data.get('all_vertical_reactions_conserved', False)}**; "
                f"stable profile cases: {data.get('stable_case_count', 0)}; "
                f"unstable profile cases: {data.get('unstable_case_count', 0)}"
            )
            for profile, values in data.get("by_profile", {}).items():
                lines.append(
                    f"- {profile}: {values.get('stable_cases', 0)} / "
                    f"{values.get('cases', 0)} stable; mean thrust "
                    f"{values.get('mean_thrust_n', 0.0):.2f} N"
                )
        elif worker == "eccentricity_middle_third_sweep":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; middle-third classifications match: "
                f"**{data.get('all_classifications_match', False)}**"
            )
        elif worker == "multi_contact_load_sharing":
            lines.append(
                f"- Cases: {data.get('cases', 0)}; force conserved: "
                f"**{data.get('all_force_conserved', False)}**; maximum reaction "
                f"error: {data.get('maximum_reaction_error_n', 0.0):.6f} N"
            )
        elif worker == "cpu_scale_benchmark":
            rows = data.get("results", [])
            if rows:
                largest = rows[-1]
                lines.append(
                    f"- Largest reference case: {largest['blocks']} blocks in "
                    f"{largest['elapsed_ms']:.3f} ms"
                )
        lines.append("")
    required = {
        "load_path_scaling", "material_sensitivity", "masonry_contact_topology",
        "world_chunking", "cpu_scale_benchmark", "multi_contact_load_sharing",
        "eccentricity_middle_third_sweep", "arch_thrust_sweep",
        "arch_profile_sweep", "foundation_bearing_sweep", "joint_contact_sweep",
        "masonry_stack_sweep", "adjacent_column_lintel_sweep",
        "combined_contact_sweep", "two_block_lateral_sweep",
        "rigid_block_rocking_sweep", "lateral_masonry_column_sweep",
        "rigid_block_dynamic_rocking_sweep",
        "rigid_block_pivot_switching_sweep",
        "block_impact_sweep",
        "bonded_stack_rocking_sweep",
    }
    missing = sorted(required - set(results))
    if missing:
        lines.extend([
            "## Missing workers", "",
            "The following worker outputs were not present in this run:", "",
            *[f"- {name}" for name in missing], "",
        ])
    lines.extend([
        "## Engineering interpretation", "",
        "These are bounded CPU experiments against the current prototype/reference "
        "model. Geometry-only and chunking studies do not establish structural "
        "capacity. The reference solver now supports grid-aligned vertical multi-contact "
        "load sharing, eccentric compression-only bearing, rigid footing full/partial/no "
        "contact, a provisional settlement proxy, four arch centreline families, single-joint friction, multi-course stack equilibrium, "
        "a biaxial combined-load contact primitive, two-block lateral load transfer, and "
        "Detailed voussoir-face compatibility, block-to-block collision, three-dimensional "
        "rocking, hinge formation, vault contact, pier bending, deformable soil, and "
        "material ageing remain unimplemented. Alternating-toe rocking is currently "
        "a single-block reference experiment and is not yet the live masonry collapse solver.", "",
        "## Next implementation gates", "",
        "1. Add two/three-block rocking and rotation thresholds from the contact edge.",
        "2. Validate rigid-body rocking and hinge mechanisms against independent analytical free-body cases.",
        "3. Connect validated joint resultants to the live arch placement and collapse runtime.",
        "4. Extend the footing model to site-parameterized deformable soil, settlement over time, and water interaction.",
        "5. Profile settlement updates and test MatrixFlow acceleration against CPU reference results.", "",
        "> CPU research output only. It is not structural certification and must not be "
        "used to approve real buildings.", "",
    ])
    return "\n".join(lines)


def aggregate(input_dir: Path, output_dir: Path, run_id: str,
              run_number: str, commit_sha: str) -> Path:
    results = collect_results(input_dir)
    if not results:
        raise RuntimeError(f"No worker result.json files found under {input_dir}")
    attempt = os.environ.get("GITHUB_RUN_ATTEMPT", "1")
    run_folder = output_dir / "runs" / f"run-{int(run_number):04d}-attempt-{attempt}"
    workers_folder = run_folder / "workers"
    workers_folder.mkdir(parents=True, exist_ok=True)
    for worker, data in sorted(results.items()):
        (workers_folder / f"{worker}.json").write_text(
            json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8"
        )
        markdown_path = next(
            (p for p in input_dir.glob("**/result.md")
             if p.parent.name.endswith(worker)),
            None,
        )
        if markdown_path is not None:
            (workers_folder / f"{worker}.md").write_text(
                markdown_path.read_text(encoding="utf-8"), encoding="utf-8"
            )
    summary = build_summary(results, run_id, run_number, commit_sha)
    summary_path = run_folder / "SUMMARY.md"
    summary_path.write_text(summary, encoding="utf-8")
    output_dir.mkdir(parents=True, exist_ok=True)
    (output_dir / "LATEST.md").write_text(
        "# Latest Medieval Forge Research Run\n\n"
        f"[Open run report](runs/{run_folder.name}/SUMMARY.md)\n\n"
        f"- Run ID: {run_id}\n- Run number: {run_number}\n"
        f"- Worker results: {len(results)}\n",
        encoding="utf-8",
    )
    return summary_path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--run-id", required=True)
    parser.add_argument("--run-number", required=True)
    parser.add_argument("--commit-sha", required=True)
    args = parser.parse_args()
    path = aggregate(
        args.input, args.output, args.run_id, args.run_number, args.commit_sha
    )
    print(f"Research report written to {path}")


if __name__ == "__main__":
    main()
