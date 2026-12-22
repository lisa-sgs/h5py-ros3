# h5py-s3

**h5py-s3** is a fork of [h5py](https://www.h5py.org/) that provides Python access to HDF5 files stored on Amazon S3 and other S3-compatible object storage services through the HDF5 ROS3 virtual file driver.

It preserves the familiar h5py API while providing ROS3 support through the `h5py_s3` Python package.

See the [h5py documentation](https://docs.h5py.org/) for general information about working with HDF5 files and datasets.

## Installation

Install the package from PyPI:

```bash
pip install h5py-s3
```

## Usage

Open an HDF5 file stored in an S3 bucket using the ROS3 driver:

```python
import h5py_s3

with h5py_s3.File(
    "s3://my-bucket/path/to/file.h5",
    mode="r",
    driver="ros3",
) as f:
    print(list(f.keys()))
```

ROS3 is a read-only HDF5 virtual file driver. Access to private buckets may require additional authentication configuration.

## Type checking

`h5py-s3` includes type annotations and stub files (`.pyi`), so static type checkers such as [mypy](https://mypy.readthedocs.io/) and [Pyright](https://github.com/microsoft/pyright) can understand its API out of the box.

No additional stub package is required.

Initial stubs located in typings are taken from [h5py-stubs](https://pypi.org/project/h5py-stubs/), so we might need some day to get those up to date if the package evolves, which probably means major changes from h5py.

## License

This project is based on h5py. See the repository's license files for licensing information.
