import os
from PIL import Image

def convert_images_in_directory(input_directory, output_directory, size=(128, 128)):
    # 确保输出目录存在
    if not os.path.exists(output_directory):
        os.makedirs(output_directory)
    
    # 遍历目录中的所有文件
    for filename in os.listdir(input_directory):
        if filename.endswith(('.png', '.jpg', '.jpeg')):  # 可以根据需要添加更多图片格式
            input_image_path = os.path.join(input_directory, filename)
            output_image_path = os.path.join(output_directory, os.path.splitext(filename)[0] + '.ico')
            
            try:
                # 打开图片并转换为ICO格式
                image = Image.open(input_image_path)
                image = image.resize(size, Image.Resampling.LANCZOS)
                image.save(output_image_path, format='ICO')
                print(f"已转换：{input_image_path} -> {output_image_path}")
            except Exception as e:
                print(f"无法转换 {input_image_path} ：{str(e)}")


# 示例用法
input_directory = 'C:/Users/Edsion/Documents/Python Scripts/png'  # 替换为你的输入目录路径
output_directory = 'C:/Users/Edsion/Documents/Python Scripts/icon'  # 替换为你的输出目录路径

convert_images_in_directory(input_directory, output_directory)