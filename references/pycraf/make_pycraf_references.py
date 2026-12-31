"""Make the frozen pycraf references that the MATLAB tests read.

Usage (pycraf 2.1.0):
    python make_pycraf_references.py check     # compare with the files here
    python make_pycraf_references.py extended  # write the extended reference

imt2020_pycraf_reference.mat holds the M.2101 single-element and composite
patterns. Its configurations are read from the file, so "check" shows that
pycraf still gives the same values. imt2020_extended_pycraf_reference.mat
holds the raw extended pattern with rho = 1 and no mechanical tilt. pycraf
applies rho to the sub-array too, so the two codes agree only at rho = 1.
"""
import pathlib
import sys
import warnings

import numpy as np
import scipy.io as sio

warnings.filterwarnings("ignore")
import astropy.units as u  # noqa: E402
import pycraf  # noqa: E402
from pycraf import antenna, conversions as cnv  # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
BASE = HERE / "imt2020_pycraf_reference.mat"
EXT = HERE / "imt2020_extended_pycraf_reference.mat"

# Asymmetric on purpose, and off both axes in steering. Config 1 is the R23
# macro panel; config 2 differs in every parameter.
EXT_CFG = [
    dict(G=6.4, Am=30.0, SLA=30.0, phi=90.0, th=65.0, dH=0.5, dV=2.1,
         NH=16, NV=8, L=3, dSub=0.7, subTilt=3.0, k=12.0),
    dict(G=5.0, Am=25.0, SLA=20.0, phi=80.0, th=60.0, dH=0.6, dV=1.4,
         NH=5, NV=4, L=2, dSub=0.6, subTilt=7.0, k=8.0),
]
EXT_STEER = np.array([[0.0, -9.0], [30.0, -5.0], [-41.0, 3.0], [55.0, -20.0]])


def element(az, el, q):
    return antenna.imt2020_single_element_pattern(
        az * u.deg, el * u.deg, q["G"] * cnv.dB, q["Am"] * cnv.dB,
        q["SLA"] * cnv.dB, q["phi"] * u.deg, q["th"] * u.deg, k=q["k"]).value


def composite(az, el, ai, ei, q):
    return antenna.imt2020_composite_pattern(
        az * u.deg, el * u.deg, ai * u.deg, ei * u.deg, q["G"] * cnv.dB,
        q["Am"] * cnv.dB, q["SLA"] * cnv.dB, q["phi"] * u.deg, q["th"] * u.deg,
        q["dH"] * cnv.dimless, q["dV"] * cnv.dimless, int(q["NH"]),
        int(q["NV"]), q["rho"] * cnv.dimless, k=q["k"]).value


def extended(az, el, ai, ei, q):
    return antenna.imt2020_composite_pattern_extended(
        az * u.deg, el * u.deg, ai * u.deg, ei * u.deg, q["G"] * cnv.dB,
        q["Am"] * cnv.dB, q["SLA"] * cnv.dB, q["phi"] * u.deg, q["th"] * u.deg,
        q["dH"] * cnv.dimless, q["dV"] * cnv.dimless,
        q["dSub"] * cnv.dimless, int(q["NH"]), int(q["NV"]), int(q["L"]),
        q["subTilt"] * u.deg, 1.0 * cnv.dimless, k=q["k"]).value


def build_extended():
    az = np.arange(-180.0, 181.0, 10.0)
    el = np.arange(-85.0, 86.0, 5.0)
    AZ, EL = np.meshgrid(az, el, indexing="ij")
    out = dict(azGrid=az, elGrid=el, steerAzEl=EXT_STEER,
               pycrafVersion=pycraf.__version__)
    for i, q in enumerate(EXT_CFG, 1):
        out[f"cfg{i}"] = q
        with np.errstate(all="ignore"):
            out[f"extended{i}"] = np.stack(
                [extended(AZ, EL, a, e, q) for a, e in EXT_STEER], axis=2)
    return out


def worst(a, b):
    assert np.array_equal(np.isfinite(a), np.isfinite(b)), "masks differ"
    f = np.isfinite(a)
    return float(np.abs(a[f] - b[f]).max())


def check():
    ref = sio.loadmat(BASE, squeeze_me=True, struct_as_record=False)
    AZ, EL = np.meshgrid(ref["azGrid"].astype(float),
                         ref["elGrid"].astype(float), indexing="ij")
    for i in (1, 2):
        q = {k: v for k, v in vars(ref[f"cfg{i}"]).items() if k[0] != "_"}
        print(f"element{i}: {worst(element(AZ, EL, q), ref[f'element{i}']):.2e} dB")
        for s, (a, e) in enumerate(ref["steerAzEl"].astype(float)):
            with np.errstate(all="ignore"):
                c = composite(AZ, EL, a, e, q)
            print(f"composite{i}[{s}]: {worst(c, ref[f'composite{i}'][:, :, s]):.2e} dB")
    if EXT.exists():
        ref, new = sio.loadmat(EXT), build_extended()
        for i in (1, 2):
            print(f"extended{i}: {worst(new[f'extended{i}'], ref[f'extended{i}']):.2e} dB")


if __name__ == "__main__":
    print("pycraf", pycraf.__version__)
    if sys.argv[1:] == ["extended"]:
        sio.savemat(EXT, build_extended(), do_compression=True)
        print("wrote", EXT.name)
    elif sys.argv[1:] == ["check"]:
        check()
    else:
        sys.exit(__doc__)
