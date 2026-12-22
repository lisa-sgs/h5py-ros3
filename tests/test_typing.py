import h5py_s3

def check_dataset(file: h5py_s3.File) -> h5py_s3.Dataset:
    dataset = file["dataset"]
    assert isinstance(dataset, h5py_s3.Dataset)
    return dataset

