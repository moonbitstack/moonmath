#!/usr/bin/env python3
"""Live differential conformance check against NumPy and SciPy."""

import json
import math
import pathlib
import shutil
import subprocess
import sys

import numpy as np
from scipy import special as sp

ROOT = pathlib.Path(__file__).resolve().parent.parent


def main():
    probe_dir = ROOT / "src" / "conformance_probe"
    shutil.rmtree(probe_dir, ignore_errors=True)
    probe_dir.mkdir(parents=True)
    try:
        (probe_dir / "moon.pkg").write_text(
            'import {\n  "moonbitstack/moonmath",\n  "moonbitstack/moonmath/special",\n}\n\npkgtype(kind: "executable")\n',
            encoding="utf-8",
        )
        (probe_dir / "main.mbt").write_text(
            """
fn main {
  let persp = @moonmath.Mat4::perspective(1.0, 1.5, 0.1, 100.0)
  let q = @moonmath.Quat::from_axis_angle(@moonmath.Vec3::unit_y(), 1.25)
  let p = q.rotate_vec3(@moonmath.Vec3::new(1.0, 0.0, 0.0))
  println("MAT:" + persp.get(0, 0).to_string() + "," + persp.get(1, 1).to_string() + "," + persp.get(2, 2).to_string() + "," + persp.get(2, 3).to_string())
  println("QUAT:" + p.x.to_string() + "," + p.y.to_string() + "," + p.z.to_string())
  println("GAMMA:" + @special.gamma(4.5).to_string())
  println("LGAMMA:" + @special.lgamma(12.25).to_string())
  println("ERF:" + @special.erf(0.75).to_string())
  println("ERFC:" + @special.erfc(1.25).to_string())
  println("BESSEL_J:" + @special.bessel_j(1.5, 3.2).to_string())
  println("ELLIPK:" + @special.ellipk(0.4).to_string())
  println("ZETA:" + @special.zeta(2.5).to_string())
}
""",
            encoding="utf-8",
        )
        res = subprocess.run(
            ["moon", "run", "src/conformance_probe", "--target", "native"],
            cwd=ROOT,
            capture_output=True,
            text=True,
        )
        if res.returncode != 0:
            print(res.stdout)
            print(res.stderr, file=sys.stderr)
            raise SystemExit(res.returncode)
    finally:
        shutil.rmtree(probe_dir, ignore_errors=True)

    vals = {}
    for line in res.stdout.splitlines():
        if ":" in line:
            k, v = line.split(":", 1)
            vals[k.strip()] = [float(x) for x in v.strip().split(",")]

    # 1. Mat4::perspective(fov_y=1.0, aspect=1.5, near=0.1, far=100.0) WebGPU depth [0, 1]
    f = 1.0 / math.tan(1.0 / 2.0)
    near, far = 0.1, 100.0
    exp_mat = [f / 1.5, f, far / (near - far), (near * far) / (near - far)]
    assert np.allclose(vals["MAT"], exp_mat, atol=1e-5, rtol=1e-5), (vals["MAT"], exp_mat)

    # 2. Quat::from_axis_angle(unit_y, 1.25).rotate_vec3((1, 0, 0)) = (cos(1.25), 0, -sin(1.25))
    exp_q = [math.cos(1.25), 0.0, -math.sin(1.25)]
    assert np.allclose(vals["QUAT"], exp_q, atol=1e-6), (vals["QUAT"], exp_q)

    # 3. SciPy special functions (Double precision)
    checks = [
        ("GAMMA", float(sp.gamma(4.5))),
        ("LGAMMA", float(sp.gammaln(12.25))),
        ("ERF", float(sp.erf(0.75))),
        ("ERFC", float(sp.erfc(1.25))),
        ("BESSEL_J", float(sp.jv(1.5, 3.2))),
        ("ELLIPK", float(sp.ellipk(0.4))),
        ("ZETA", float(sp.zeta(2.5))),
    ]
    for name, ref in checks:
        got = vals[name][0]
        err = abs(got - ref)
        assert err <= 1e-11 * max(1.0, abs(ref)), f"{name}: got={got} ref={ref} err={err}"

    print(json.dumps({"mat_quat": "ok", "scipy_special_checks": len(checks), "status": "ok"}))


if __name__ == "__main__":
    main()
