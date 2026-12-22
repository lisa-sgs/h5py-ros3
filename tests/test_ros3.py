import h5py_s3 as h5py


def test_read_h5_file_from_s3():
    url = "s3://rhdf5-public/rhdf5ex_t_float_3d.h5"

    with h5py.File(url, mode="r", driver="ros3") as f:
        assert list(f.keys()) == ["a1"]
